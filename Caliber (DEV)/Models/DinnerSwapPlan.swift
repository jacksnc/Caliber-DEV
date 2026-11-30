import Foundation
import SwiftData

enum DinnerSource: Codable, Hashable {
  case recipe(UUID)
  case restaurantOrder(UUID)
}

struct DinnerChoice: Codable, Equatable {
  let source: DinnerSource
  let amount: Double
  let recipeUnit: RecipePortionUnit
}

/// Numeric values frozen at the point the user saves or confirms a plan.
struct DinnerSnapshot: Codable, Equatable {
  let choice: DinnerChoice
  let name: String
  let servingDescription: String
  let totals: MacroTotals
  var orderUpdatedAt: Date? = nil
}

@Model
final class DinnerSwapPlan {
  @Attribute(.unique) var dayKey: String
  var selectionData: Data? = nil
  var confirmedEntryID: UUID? = nil

  init(dayKey: String) { self.dayKey = dayKey }

  var selection: DinnerSnapshot? {
    guard let selectionData else { return nil }
    return try? JSONDecoder().decode(DinnerSnapshot.self, from: selectionData)
  }
}

@MainActor
enum DinnerSwapEditor {
  enum Issue: LocalizedError, Equatable {
    case unavailable, invalidPortion, menuReviewRequired, sourceChanged, alreadyLogged

    var errorDescription: String? {
      switch self {
      case .unavailable: "Choose an available saved meal or order."
      case .invalidPortion: "Enter a valid portion greater than zero."
      case .menuReviewRequired: "Open the saved order to review its menu changes."
      case .sourceChanged: "The meal changed. Review the updated details and try again."
      case .alreadyLogged: "This dinner is already in your diary."
      }
    }
  }

  static func resolve(
    _ choice: DinnerChoice, meals: [SavedMeal], orders: [SavedRestaurantOrder],
    templates: [BuildableItemTemplate], locale: Locale
  ) throws -> DinnerSnapshot {
    guard choice.amount.isFinite, choice.amount > 0 else { throw Issue.invalidPortion }
    let amount = NutritionInput.format(choice.amount, locale: locale)
    switch choice.source {
    case .recipe(let id):
      guard let meal = meals.first(where: { $0.id == id }) else { throw Issue.unavailable }
      let batch = try RecipeEditor.batch(for: meal)
      let totals = try batch.portion(amount: choice.amount, unit: choice.recipeUnit)
      let serving =
        choice.recipeUnit == .cookedGrams
        ? "\(amount) cooked g" : "\(amount) \(choice.amount == 1 ? "serving" : "servings")"
      return DinnerSnapshot(
        choice: choice, name: meal.name, servingDescription: serving, totals: totals)
    case .restaurantOrder(let id):
      guard let order = orders.first(where: { $0.id == id }),
        let template = templates.first(where: { $0.id == order.templateID })
      else { throw Issue.unavailable }
      let builder = BuildYourOwnViewModel(template: template)
      let review = builder.restore(order)
      guard !review.needsReview, builder.canAdd else { throw Issue.menuReviewRequired }
      let totals = (review.customTotals ?? builder.totals).scaled(by: choice.amount)
      guard totals.isValid else { throw Issue.invalidPortion }
      return DinnerSnapshot(
        choice: choice, name: order.name,
        servingDescription: "\(amount) \(choice.amount == 1 ? "item" : "items")", totals: totals,
        orderUpdatedAt: order.updatedAt)
    }
  }

  /// Saving a plan is a single write; confirming it also saves one independent diary snapshot.
  /// Existing diary entries and unrelated pending changes remain intact on failure.
  static func save(
    _ reviewed: DinnerSnapshot, date: Date, calendar: Calendar, locale: Locale,
    logDinner: Bool, in context: ModelContext,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    guard date.timeIntervalSinceReferenceDate.isFinite else { throw Issue.unavailable }
    let key = TrainingDayPlan.dayKey(for: date, calendar: calendar)
    let existing = try plan(for: key, in: context)
    if try hasLoggedEntry(existing, in: context) { throw Issue.alreadyLogged }
    let current = try resolve(
      reviewed.choice, meals: context.fetch(FetchDescriptor<SavedMeal>()),
      orders: context.fetch(FetchDescriptor<SavedRestaurantOrder>()),
      templates: context.fetch(FetchDescriptor<BuildableItemTemplate>()), locale: locale)
    guard current == reviewed else { throw Issue.sourceChanged }
    let data = try JSONEncoder().encode(reviewed)
    let plan = existing ?? DinnerSwapPlan(dayKey: key)
    let previousData = plan.selectionData
    let previousEntryID = plan.confirmedEntryID
    var insertedFood: FoodItem?
    var insertedEntry: DiaryEntry?

    if existing == nil { context.insert(plan) }
    plan.selectionData = data
    if logDinner {
      let totals = reviewed.totals
      let food = FoodItem(
        name: reviewed.name, calories: totals.calories, proteinGrams: totals.protein,
        carbGrams: totals.carbs, fatGrams: totals.fat,
        servingDescription: reviewed.servingDescription,
        sourceType: reviewed.orderUpdatedAt == nil ? .generic : .restaurantMenuItem)
      let entry = DiaryEntry(date: date, mealType: .dinner, foodItem: food)
      context.insert(food)
      context.insert(entry)
      plan.confirmedEntryID = entry.id
      insertedFood = food
      insertedEntry = entry
    }
    do {
      try persist(context)
    } catch {
      if let insertedEntry { context.delete(insertedEntry) }
      if let insertedFood { context.delete(insertedFood) }
      if existing == nil {
        context.delete(plan)
      } else {
        plan.selectionData = previousData
        plan.confirmedEntryID = previousEntryID
      }
      throw error
    }
  }

  static func clear(_ plan: DinnerSwapPlan, in context: ModelContext) throws {
    guard try !hasLoggedEntry(plan, in: context) else { throw Issue.alreadyLogged }
    let previous = plan.selectionData
    plan.selectionData = nil
    do {
      try context.save()
    } catch {
      plan.selectionData = previous
      throw error
    }
  }

  private static func plan(for key: String, in context: ModelContext) throws -> DinnerSwapPlan? {
    try context.fetch(FetchDescriptor<DinnerSwapPlan>(predicate: #Predicate { $0.dayKey == key }))
      .first
  }

  private static func hasLoggedEntry(_ plan: DinnerSwapPlan?, in context: ModelContext) throws
    -> Bool
  {
    guard let entryID = plan?.confirmedEntryID else { return false }
    return try context.fetchCount(
      FetchDescriptor<DiaryEntry>(predicate: #Predicate { $0.id == entryID })) > 0
  }
}
