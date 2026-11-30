//
//  SavedRestaurantOrder.swift
//  Caliber (DEV)
//

import Foundation
import SwiftData

/// One builder choice as it looked when the order was saved. The IDs restore
/// the choice; the name and nutrition only tell a later review what changed.
struct SavedRestaurantOrderSelection: Codable, Equatable, Hashable {
  var categoryID: UUID
  var categoryName: String
  var optionID: UUID
  var optionName: String
  var calories: Double
  var protein: Double
  var carbs: Double
  var fat: Double
  var supportsDouble: Bool
  var isDoubled: Bool

  init(
    categoryID: UUID, categoryName: String, optionID: UUID, optionName: String,
    calories: Double, protein: Double, carbs: Double, fat: Double,
    supportsDouble: Bool, isDoubled: Bool
  ) {
    self.categoryID = categoryID
    self.categoryName = categoryName
    self.optionID = optionID
    self.optionName = optionName
    self.calories = calories
    self.protein = protein
    self.carbs = carbs
    self.fat = fat
    self.supportsDouble = supportsDouble
    self.isDoubled = isDoubled
  }

  init(option: BuildComponentOption, category: BuildComponentCategory, isDoubled: Bool) {
    self.init(
      categoryID: category.id, categoryName: category.name,
      optionID: option.id, optionName: option.name,
      calories: option.calories, protein: option.protein,
      carbs: option.carbs, fat: option.fat,
      supportsDouble: option.supportsDouble, isDoubled: isDoubled)
  }

  /// Whether the menu still lists this option with the same name and values.
  func matches(_ option: BuildComponentOption) -> Bool {
    option.name == optionName && option.calories == calories && option.protein == protein
      && option.carbs == carbs && option.fat == fat
  }
}

/// A user's usual build-your-own order (lifter workflows, feature 3).
/// It stores the chosen option IDs, supported double portions, quantity and
/// any explicit macro adjustment. It is not a recipe and never logs food:
/// diary entries keep their own snapshots, so editing or removing an order
/// leaves past logs unchanged. Data stays on the device with the rest of the
/// app's SwiftData store.
@Model
final class SavedRestaurantOrder {
  var id: UUID = UUID()
  /// Friendly name the user chose, e.g. "Usual bowl".
  var name: String = ""
  /// The `BuildableItemTemplate.id` to reopen. Not a relationship, so a menu
  /// update that removes the template cannot cascade into the user's orders.
  var templateID: UUID = UUID()
  /// Names when saved, used for display and to notice a rename.
  var templateName: String = ""
  var restaurantName: String? = nil
  /// Number of assembled items to log. Always greater than zero.
  var quantity: Double = 1
  /// JSON-encoded `[SavedRestaurantOrderSelection]`, in builder order.
  var selectionsData: Data = Data()
  /// An explicit per-item macro adjustment the user entered. All four are set
  /// together or none are; nothing is inferred from the menu.
  var customCalories: Double? = nil
  var customProtein: Double? = nil
  var customCarbs: Double? = nil
  var customFat: Double? = nil
  var createdAt: Date = Date()
  var updatedAt: Date = Date()

  init(
    name: String, templateID: UUID, templateName: String, restaurantName: String?,
    quantity: Double, selections: [SavedRestaurantOrderSelection],
    customTotals: MacroTotals?, now: Date = .now
  ) {
    self.id = UUID()
    self.name = name
    self.templateID = templateID
    self.templateName = templateName
    self.restaurantName = restaurantName
    self.quantity = quantity
    self.selectionsData = Self.encode(selections)
    self.createdAt = now
    self.updatedAt = now
    self.customTotals = customTotals
  }

  /// The saved choices, or nil when the stored data can't be read.
  var selections: [SavedRestaurantOrderSelection]? {
    get { try? JSONDecoder().decode([SavedRestaurantOrderSelection].self, from: selectionsData) }
    set { selectionsData = Self.encode(newValue ?? []) }
  }

  var customTotals: MacroTotals? {
    get {
      guard let customCalories, let customProtein, let customCarbs, let customFat else {
        return nil
      }
      return MacroTotals(
        calories: customCalories, protein: customProtein, carbs: customCarbs, fat: customFat)
    }
    set {
      customCalories = newValue?.calories
      customProtein = newValue?.protein
      customCarbs = newValue?.carbs
      customFat = newValue?.fat
    }
  }

  /// A short, readable list of the saved choices, e.g. "Bowl, Chicken ×2".
  var selectionSummary: String {
    (selections ?? []).map { $0.isDoubled ? "\($0.optionName) ×2" : $0.optionName }
      .joined(separator: ", ")
  }

  private static func encode(_ selections: [SavedRestaurantOrderSelection]) -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return (try? encoder.encode(selections)) ?? Data()
  }
}

/// What the builder would save. Edits stay in this value (and the builder's
/// view model) until the user explicitly saves, so a draft never changes the
/// stored order by itself.
struct SavedRestaurantOrderDraft: Equatable {
  var name: String
  var templateID: UUID
  var templateName: String
  var restaurantName: String?
  var quantity: Double
  var selections: [SavedRestaurantOrderSelection]
  var customTotals: MacroTotals?
}

/// Something about a saved order that no longer matches the current menu.
/// Any issue asks for a deliberate review before logging or re-saving.
enum SavedRestaurantOrderIssue: Equatable, Hashable {
  case unreadableSelections
  case templateRenamed(from: String, to: String)
  case optionRemoved(optionName: String, categoryName: String)
  case optionChanged(optionName: String)
  case doubleUnavailable(optionName: String)
  case extraChoiceDropped(optionName: String, categoryName: String)
  case requiredChoiceMissing(categoryName: String)
  case invalidQuantity
  case customNutritionCleared(calories: Double, protein: Double, carbs: Double, fat: Double)

  func message(locale: Locale) -> String {
    switch self {
    case .unreadableSelections:
      return "This order's saved choices couldn't be read. Choose the options again."
    case .templateRenamed(let from, let to):
      return "This menu item was renamed from “\(from)” to “\(to)”."
    case .optionRemoved(let option, let category):
      return "“\(option)” is no longer on the menu. Pick a replacement in \(category)."
    case .optionChanged(let option):
      return "“\(option)” changed on the menu. Totals use the current menu values."
    case .doubleUnavailable(let option):
      return "A double portion of “\(option)” is no longer offered, so it's set to regular."
    case .extraChoiceDropped(let option, let category):
      return "\(category) now allows one choice, so “\(option)” was left out."
    case .requiredChoiceMissing(let category):
      return "\(category) now needs a choice."
    case .invalidQuantity:
      return "The saved quantity couldn't be used, so it's set to 1."
    case .customNutritionCleared(let calories, let protein, let carbs, let fat):
      let values =
        "\(NutritionInput.format(calories, locale: locale)) cal, "
        + "\(NutritionInput.format(protein, locale: locale))g protein, "
        + "\(NutritionInput.format(carbs, locale: locale))g carbs, "
        + "\(NutritionInput.format(fat, locale: locale))g fat"
      return
        "Your saved macro adjustment (\(values)) wasn't applied because the menu changed. Adjust again if it still fits."
    }
  }
}

/// The result of reopening an order in the builder.
struct SavedRestaurantOrderReview: Equatable {
  var issues: [SavedRestaurantOrderIssue]
  var quantity: Double
  /// Restored only when nothing on the menu changed.
  var customTotals: MacroTotals?

  var needsReview: Bool { !issues.isEmpty }
}

/// Creates, updates and removes saved orders. None of these touch the diary.
@MainActor
enum SavedRestaurantOrderEditor {
  enum EditorError: LocalizedError, Equatable {
    case emptyName
    case invalidQuantity
    case noSelections
    case unsupportedDouble
    case invalidNutrition

    var errorDescription: String? {
      switch self {
      case .emptyName: return "Give this order a name."
      case .invalidQuantity: return "Use a quantity greater than zero."
      case .noSelections: return "Choose at least one option before saving the order."
      case .unsupportedDouble: return "Only options the menu offers as double can be doubled."
      case .invalidNutrition: return "Use numbers of zero or greater for adjusted macros."
      }
    }
  }

  /// Returns the draft with a trimmed name, or throws the first problem.
  static func validated(_ draft: SavedRestaurantOrderDraft) throws -> SavedRestaurantOrderDraft {
    var draft = draft
    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !draft.name.isEmpty else { throw EditorError.emptyName }
    guard draft.quantity.isFinite, draft.quantity > 0 else { throw EditorError.invalidQuantity }
    guard !draft.selections.isEmpty else { throw EditorError.noSelections }
    guard draft.selections.allSatisfy({ !$0.isDoubled || $0.supportsDouble }) else {
      throw EditorError.unsupportedDouble
    }
    if let custom = draft.customTotals, !custom.isValid { throw EditorError.invalidNutrition }
    return draft
  }

  @discardableResult
  static func create(
    _ draft: SavedRestaurantOrderDraft, in context: ModelContext, now: Date = .now,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws -> SavedRestaurantOrder {
    let draft = try validated(draft)
    let order = SavedRestaurantOrder(
      name: draft.name, templateID: draft.templateID, templateName: draft.templateName,
      restaurantName: draft.restaurantName, quantity: draft.quantity,
      selections: draft.selections, customTotals: draft.customTotals, now: now)
    context.insert(order)
    do { try persist(context) } catch {
      // Remove only this attempted order; other unsaved app work is kept.
      context.delete(order)
      throw error
    }
    return order
  }

  static func update(
    _ order: SavedRestaurantOrder, with draft: SavedRestaurantOrderDraft,
    in context: ModelContext, now: Date = .now,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    let draft = try validated(draft)
    let previous = Snapshot(order)
    apply(draft, to: order)
    order.updatedAt = now
    do { try persist(context) } catch {
      previous.restore(order)
      throw error
    }
  }

  /// Removes only the order. Diary entries logged from it keep their foods.
  static func delete(
    _ order: SavedRestaurantOrder, in context: ModelContext,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    // A failed SwiftData delete cannot reliably be canceled by re-inserting
    // the same object. Isolate removal so the caller's pending edits survive.
    let removal = ModelContext(context.container)
    removal.autosaveEnabled = false
    let id = order.id
    let descriptor = FetchDescriptor<SavedRestaurantOrder>(predicate: #Predicate { $0.id == id })
    guard let stored = try removal.fetch(descriptor).first else { return }
    removal.delete(stored)
    try persist(removal)
  }

  /// Exact stored values, so a failed save restores even unreadable data as it was.
  private struct Snapshot {
    let name: String
    let templateID: UUID
    let templateName: String
    let restaurantName: String?
    let quantity: Double
    let selectionsData: Data
    let customTotals: MacroTotals?
    let updatedAt: Date

    init(_ order: SavedRestaurantOrder) {
      name = order.name
      templateID = order.templateID
      templateName = order.templateName
      restaurantName = order.restaurantName
      quantity = order.quantity
      selectionsData = order.selectionsData
      customTotals = order.customTotals
      updatedAt = order.updatedAt
    }

    func restore(_ order: SavedRestaurantOrder) {
      order.name = name
      order.templateID = templateID
      order.templateName = templateName
      order.restaurantName = restaurantName
      order.quantity = quantity
      order.selectionsData = selectionsData
      order.customTotals = customTotals
      order.updatedAt = updatedAt
    }
  }

  private static func apply(_ draft: SavedRestaurantOrderDraft, to order: SavedRestaurantOrder) {
    order.name = draft.name
    order.templateID = draft.templateID
    order.templateName = draft.templateName
    order.restaurantName = draft.restaurantName
    order.quantity = draft.quantity
    order.selections = draft.selections
    order.customTotals = draft.customTotals
  }
}
