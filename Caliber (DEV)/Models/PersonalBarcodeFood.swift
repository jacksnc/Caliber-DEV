import Foundation
import SwiftData

/// A package label the person confirmed for one exact barcode on this device. A later lookup
/// of the same GTIN finds it before any offline or online catalog. It is never sent anywhere,
/// never edits a source catalog, and logging from it still creates an independent diary copy,
/// so replacing or removing it leaves past diary records exactly as they were logged.
@Model
final class PersonalBarcodeFood {
  var id: UUID = UUID()
  /// The 14-digit identity (`BarcodeValue.gtin14`), so UPC-A and its zero-padded EAN-13 or
  /// GTIN-14 forms are the same package. Text, never an integer, so leading zeroes stay.
  @Attribute(.unique) var gtin14: String = ""
  /// The normalized code as it is shown (`BarcodeValue.normalize`).
  var barcode: String = ""
  var name: String = ""
  /// The serving exactly as the label states it, for example "1 bottle (340 ml)".
  var servingDescription: String = ""
  /// Grams in that serving, only when the person entered the label's own gram weight.
  /// Nil for volumes and for labels without a mass; millilitres are never treated as grams.
  var servingGrams: Double?
  var calories: Double = 0
  var proteinGrams: Double = 0
  var carbGrams: Double = 0
  var fatGrams: Double = 0
  var createdAt: Date = Date()
  var updatedAt: Date = Date()

  init(
    gtin14: String, barcode: String, name: String, servingDescription: String,
    servingGrams: Double?, calories: Double, proteinGrams: Double, carbGrams: Double,
    fatGrams: Double, now: Date = .now
  ) {
    self.id = UUID()
    self.gtin14 = gtin14
    self.barcode = barcode
    self.name = name
    self.servingDescription = servingDescription
    self.servingGrams = servingGrams
    self.calories = calories
    self.proteinGrams = proteinGrams
    self.carbGrams = carbGrams
    self.fatGrams = fatGrams
    self.createdAt = now
    self.updatedAt = now
  }
}

extension PersonalBarcodeFood {
  static let sourceName = "Your saved label"

  /// The saved label as a lookup result, so it opens the same portion review as a catalog hit.
  var product: BarcodeNutritionProduct {
    BarcodeNutritionProduct(
      barcode: barcode, name: name, brand: nil,
      calories: calories, proteinGrams: proteinGrams, carbGrams: carbGrams, fatGrams: fatGrams,
      basisDescription: servingDescription, basisGrams: servingGrams,
      sourceURL: nil,
      sourceName: Self.sourceName,
      attribution: "You confirmed this label for this barcode on this device.",
      sourceNote:
        "Saved from your own package label. If the recipe or package changed, edit or remove the saved label.",
      isPersonal: true)
  }
}

/// The values the person confirmed, before they are stored. Every field comes from the label;
/// nothing is estimated.
struct PersonalBarcodeFoodDraft: Equatable {
  var name = ""
  var servingDescription = ""
  /// Optional: the gram weight printed for the serving.
  var servingGrams = ""
  var calories = ""
  var protein = ""
  var carbs = ""
  var fat = ""

  init(
    name: String = "", servingDescription: String = "", servingGrams: String = "",
    calories: String = "", protein: String = "", carbs: String = "", fat: String = ""
  ) {
    self.name = name
    self.servingDescription = servingDescription
    self.servingGrams = servingGrams
    self.calories = calories
    self.protein = protein
    self.carbs = carbs
    self.fat = fat
  }

  init(_ food: PersonalBarcodeFood, locale: Locale = .current) {
    self.init(
      name: food.name, servingDescription: food.servingDescription,
      servingGrams: food.servingGrams.map { NutritionInput.format($0, locale: locale) } ?? "",
      calories: NutritionInput.format(food.calories, locale: locale),
      protein: NutritionInput.format(food.proteinGrams, locale: locale),
      carbs: NutritionInput.format(food.carbGrams, locale: locale),
      fat: NutritionInput.format(food.fatGrams, locale: locale))
  }

  /// Fills the fields the on-device label reader found; the person still checks each one.
  mutating func apply(_ prefill: FoodEntryPrefill) {
    if !prefill.name.isEmpty { name = prefill.name }
    if !prefill.servingDescription.isEmpty, prefill.servingDescription != servingDescription {
      servingDescription = prefill.servingDescription
      // A gram weight confirmed for the old serving cannot carry over to the new one.
      servingGrams = ""
    }
    if !prefill.calories.isEmpty { calories = prefill.calories }
    if !prefill.protein.isEmpty { protein = prefill.protein }
    if !prefill.carbs.isEmpty { carbs = prefill.carbs }
    if !prefill.fat.isEmpty { fat = prefill.fat }
  }

  struct Values: Equatable {
    let name: String
    let servingDescription: String
    let servingGrams: Double?
    let totals: MacroTotals
  }

  /// The checked values, or the first problem in plain language.
  func validated(locale: Locale = .current) throws -> Values {
    let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    let serving = servingDescription.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty else { throw PersonalBarcodeFoodError.missingName }
    guard !serving.isEmpty else { throw PersonalBarcodeFoodError.missingServing }
    var grams: Double?
    let gramsText = servingGrams.trimmingCharacters(in: .whitespacesAndNewlines)
    if !gramsText.isEmpty {
      guard let value = NutritionInput.quantity(gramsText, locale: locale), value.isFinite else {
        throw PersonalBarcodeFoodError.invalidServingGrams
      }
      grams = value
    }
    guard
      let totals = NutritionInput.totals(
        calories: calories, protein: protein, carbs: carbs, fat: fat, locale: locale),
      totals.isValid
    else { throw PersonalBarcodeFoodError.invalidNutrition }
    return Values(name: name, servingDescription: serving, servingGrams: grams, totals: totals)
  }
}

enum PersonalBarcodeFoodError: LocalizedError, Equatable {
  case invalidBarcode
  case missingName
  case missingServing
  case invalidServingGrams
  case invalidNutrition
  case storeFailed

  var errorDescription: String? {
    switch self {
    case .invalidBarcode: "This barcode is not a valid GTIN, so it cannot be remembered."
    case .missingName: "Enter the food's name from the package."
    case .missingServing: "Enter the serving exactly as the label states it."
    case .invalidServingGrams:
      "Leave the gram weight empty, or enter the grams the label prints for one serving."
    case .invalidNutrition:
      "Enter calories, protein, carbs and fat as zero or more, exactly as the label shows."
    case .storeFailed: "The saved label could not be stored. Try again."
    }
  }
}

/// Local storage for saved labels. One record per GTIN; saving the same code replaces it.
@MainActor
enum PersonalBarcodeFoodStore {
  static func find(_ rawCode: String, in context: ModelContext) -> PersonalBarcodeFood? {
    guard let key = try? BarcodeValue.gtin14(rawCode) else { return nil }
    return try? record(for: key, in: context)
  }

  @discardableResult
  static func save(
    _ draft: PersonalBarcodeFoodDraft, for rawCode: String, in context: ModelContext,
    locale: Locale = .current, now: Date = .now,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws -> PersonalBarcodeFood {
    guard let code = try? BarcodeValue.normalize(rawCode),
      let key = try? BarcodeValue.gtin14(code)
    else { throw PersonalBarcodeFoodError.invalidBarcode }
    let values = try draft.validated(locale: locale)
    let existing = try record(for: key, in: context)
    let previous = existing?.product
    let previousDate = existing?.updatedAt
    let food =
      existing
      ?? PersonalBarcodeFood(
        gtin14: key, barcode: code, name: values.name,
        servingDescription: values.servingDescription, servingGrams: values.servingGrams,
        calories: values.totals.calories, proteinGrams: values.totals.protein,
        carbGrams: values.totals.carbs, fatGrams: values.totals.fat, now: now)
    if existing == nil {
      context.insert(food)
    } else {
      assign(values, barcode: code, date: now, to: food)
    }
    do {
      try persist(context)
    } catch {
      if let previous, let previousDate {
        let old = PersonalBarcodeFoodDraft.Values(
          name: previous.name, servingDescription: previous.basisDescription,
          servingGrams: previous.basisGrams,
          totals: MacroTotals(
            calories: previous.calories, protein: previous.proteinGrams,
            carbs: previous.carbGrams, fat: previous.fatGrams))
        assign(old, barcode: previous.barcode, date: previousDate, to: food)
      } else {
        context.delete(food)
      }
      throw PersonalBarcodeFoodError.storeFailed
    }
    return food
  }

  @discardableResult
  static func remove(_ rawCode: String, in context: ModelContext) throws -> Bool {
    guard let key = try? BarcodeValue.gtin14(rawCode) else { return false }
    // Isolate the delete so a failed save can leave the shared context alone.
    let removal = ModelContext(context.container)
    removal.autosaveEnabled = false
    guard let food = try record(for: key, in: removal) else { return false }
    removal.delete(food)
    do {
      try removal.save()
    } catch {
      throw PersonalBarcodeFoodError.storeFailed
    }
    return true
  }

  private static func record(for key: String, in context: ModelContext) throws
    -> PersonalBarcodeFood?
  {
    var descriptor = FetchDescriptor<PersonalBarcodeFood>(
      predicate: #Predicate { $0.gtin14 == key })
    descriptor.fetchLimit = 1
    return try context.fetch(descriptor).first
  }

  private static func assign(
    _ values: PersonalBarcodeFoodDraft.Values, barcode: String, date: Date,
    to food: PersonalBarcodeFood
  ) {
    food.barcode = barcode
    food.name = values.name
    food.servingDescription = values.servingDescription
    food.servingGrams = values.servingGrams
    food.calories = values.totals.calories
    food.proteinGrams = values.totals.protein
    food.carbGrams = values.totals.carbs
    food.fatGrams = values.totals.fat
    food.updatedAt = date
  }
}
