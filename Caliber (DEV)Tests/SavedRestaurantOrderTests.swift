import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@Suite("Saved restaurant orders")
@MainActor
struct SavedRestaurantOrderTests {
  private struct PersistFailure: Error {}

  private struct Fixture {
    let template: BuildableItemTemplate
    let base: BuildComponentCategory
    let protein: BuildComponentCategory
    let toppings: BuildComponentCategory
    var burrito: BuildComponentOption { base.options[0] }
    var chicken: BuildComponentOption { protein.options[0] }
    var steak: BuildComponentOption { protein.options[1] }
    var cheese: BuildComponentOption { toppings.options[0] }
    var lettuce: BuildComponentOption { toppings.options[1] }
  }

  private func fixture() -> Fixture {
    let base = BuildComponentCategory(
      name: "Entrée", selectionType: .single, isRequired: true, sortOrder: 0)
    base.options = [
      BuildComponentOption(name: "Burrito", calories: 290, protein: 8, carbs: 50, fat: 9),
      BuildComponentOption(name: "Bowl", calories: 0, protein: 0, carbs: 0, fat: 0),
    ]
    let protein = BuildComponentCategory(
      name: "Protein", selectionType: .single, isRequired: false, sortOrder: 1)
    protein.options = [
      BuildComponentOption(
        name: "Chicken", calories: 180, protein: 32.5, carbs: 1, fat: 7, supportsDouble: true),
      BuildComponentOption(
        name: "Steak", calories: 150, protein: 21, carbs: 1, fat: 6, supportsDouble: true),
    ]
    let toppings = BuildComponentCategory(
      name: "Toppings", selectionType: .multiple, isRequired: false, sortOrder: 2)
    toppings.options = [
      BuildComponentOption(name: "Cheese", calories: 110, protein: 6, carbs: 1, fat: 9),
      BuildComponentOption(name: "Lettuce", calories: 5, protein: 0.1, carbs: 1, fat: 0),
    ]
    let template = BuildableItemTemplate(name: "Build Your Own Entrée")
    template.categories = [toppings, protein, base]
    return Fixture(template: template, base: base, protein: protein, toppings: toppings)
  }

  /// Burrito, double chicken, cheese and lettuce.
  private func usualModel(_ f: Fixture) -> BuildYourOwnViewModel {
    let model = BuildYourOwnViewModel(template: f.template)
    model.toggle(f.burrito, in: f.base)
    model.toggleDouble(f.chicken, in: f.protein)
    model.toggle(f.cheese, in: f.toppings)
    model.toggle(f.lettuce, in: f.toppings)
    return model
  }

  private func draft(
    _ model: BuildYourOwnViewModel, name: String = "Usual burrito", quantity: Double = 1.5,
    custom: MacroTotals? = nil
  ) -> SavedRestaurantOrderDraft {
    SavedRestaurantOrderDraft(
      name: name, templateID: model.template.id, templateName: model.template.name,
      restaurantName: "Chipotle", quantity: quantity, selections: model.orderSelections,
      customTotals: custom)
  }

  /// Swift Testing makes a new suite value per test, so each test gets its own store.
  private let container: ModelContainer

  init() throws {
    // Only the models these tests touch, plus their relationship targets. The
    // app's shared schema registration is owned by the integrating lead.
    let schema = Schema([
      SavedRestaurantOrder.self, DiaryEntry.self, FoodItem.self, MenuItem.self,
      MenuItemModifier.self, Restaurant.self, BuildableItemTemplate.self,
      BuildComponentCategory.self, BuildComponentOption.self,
    ])
    container = try ModelContainer(
      for: schema,
      configurations: [
        ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
      ])
  }

  private func makeContext() throws -> ModelContext {
    let context = ModelContext(container)
    context.autosaveEnabled = false
    return context
  }

  private func savedOrder(
    _ f: Fixture, custom: MacroTotals? = nil, in context: ModelContext
  ) throws -> SavedRestaurantOrder {
    try SavedRestaurantOrderEditor.create(draft(usualModel(f), custom: custom), in: context)
  }

  // MARK: Round trip

  @Test("A saved order reopens with the same choices, double portion and quantity")
  func roundTrip() throws {
    let f = fixture()
    let context = try makeContext()
    let original = usualModel(f)
    let custom = MacroTotals(calories: 700.25, protein: 75.5, carbs: 52, fat: 31.125)
    let order = try SavedRestaurantOrderEditor.create(draft(original, custom: custom), in: context)

    // Read it back through a fresh context, as a relaunch would.
    let reread = ModelContext(context.container)
    let stored = try #require(try reread.fetch(FetchDescriptor<SavedRestaurantOrder>()).first)
    #expect(stored.id == order.id)
    #expect(stored.name == "Usual burrito")
    #expect(stored.templateID == f.template.id)

    let restored = BuildYourOwnViewModel(template: f.template)
    let review = restored.restore(stored)
    #expect(review.issues.isEmpty)
    #expect(!review.needsReview)
    #expect(review.quantity == 1.5)
    #expect(review.customTotals == custom)
    #expect(restored.selections == original.selections)
    #expect(restored.doubledOptionIDs == [f.chicken.id])
    #expect(restored.totals == original.totals)
    #expect(restored.totals.calories == 765)
    #expect(restored.orderSelections == original.orderSelections)
    #expect(stored.selectionSummary == "Burrito, Chicken ×2, Cheese, Lettuce")
  }

  @Test("Saving an order never logs food")
  func savingDoesNotLog() throws {
    let f = fixture()
    let context = try makeContext()
    _ = try savedOrder(f, in: context)
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<FoodItem>()) == 0)
  }

  @Test("An order without a macro adjustment restores menu values only")
  func noCustomTotals() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    #expect(order.customCalories == nil && order.customFat == nil)
    let review = BuildYourOwnViewModel(template: f.template).restore(order)
    #expect(review.customTotals == nil)
    #expect(review.issues.isEmpty)
  }

  // MARK: Drafts, re-saving and removal

  @Test("Builder swaps stay a draft until the order is explicitly re-saved")
  func swapsStayDraftUntilSaved() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let savedData = order.selectionsData
    let createdAt = order.createdAt

    let model = BuildYourOwnViewModel(template: f.template)
    model.restore(order)
    model.toggle(f.steak, in: f.protein)  // Swap protein for one log.
    #expect(order.selectionsData == savedData)
    #expect(model.doubledOptionIDs.isEmpty)

    let later = createdAt.addingTimeInterval(60)
    try SavedRestaurantOrderEditor.update(
      order, with: draft(model, name: "  Steak burrito  ", quantity: 1), in: context, now: later)
    #expect(order.name == "Steak burrito")
    #expect(order.quantity == 1)
    #expect(order.createdAt == createdAt)
    #expect(order.updatedAt == later)
    #expect(try context.fetchCount(FetchDescriptor<SavedRestaurantOrder>()) == 1)

    let reopened = BuildYourOwnViewModel(template: f.template)
    #expect(reopened.restore(order).issues.isEmpty)
    #expect(reopened.isSelected(f.steak, in: f.protein))
    #expect(!reopened.isSelected(f.chicken, in: f.protein))
  }

  @Test("A failed update keeps the stored order exactly as it was")
  func failedUpdateRollsBack() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(
      f, custom: MacroTotals(calories: 1, protein: 2, carbs: 3, fat: 4), in: context)
    let before = (
      order.name, order.quantity, order.selectionsData, order.customTotals, order.updatedAt
    )
    let model = BuildYourOwnViewModel(template: f.template)
    model.toggle(f.burrito, in: f.base)
    #expect(throws: PersistFailure.self) {
      try SavedRestaurantOrderEditor.update(
        order, with: draft(model, name: "Other", quantity: 3), in: context,
        persist: { _ in throw PersistFailure() })
    }
    #expect(order.name == before.0)
    #expect(order.quantity == before.1)
    #expect(order.selectionsData == before.2)
    #expect(order.customTotals == before.3)
    #expect(order.updatedAt == before.4)
  }

  @Test("A failed create leaves no order behind")
  func failedCreateRollsBack() throws {
    let f = fixture()
    let context = try makeContext()
    #expect(throws: PersistFailure.self) {
      try SavedRestaurantOrderEditor.create(
        draft(usualModel(f)), in: context, persist: { _ in throw PersistFailure() })
    }
    #expect(try context.fetchCount(FetchDescriptor<SavedRestaurantOrder>()) == 0)
  }

  @Test("Removing an order keeps meals already logged")
  func removeKeepsDiary() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let food = FoodItem(
      name: "Chipotle — Build Your Own Entrée (Burrito, Chicken ×2)", calories: 650,
      proteinGrams: 73, carbGrams: 52, fatGrams: 23, servingDescription: "1 item",
      sourceType: .restaurantMenuItem)
    let entry = DiaryEntry(date: .now, mealType: .dinner, foodItem: food, quantity: 1.5)
    context.insert(food)
    context.insert(entry)
    try context.save()

    try SavedRestaurantOrderEditor.delete(order, in: context)
    #expect(try context.fetchCount(FetchDescriptor<SavedRestaurantOrder>()) == 0)
    let logged = try #require(try context.fetch(FetchDescriptor<DiaryEntry>()).first)
    #expect(logged.calories == 975)
    #expect(logged.mealType == .dinner)
    #expect(logged.foodItem?.name == food.name)
  }

  @Test("A failed removal keeps the order")
  func failedRemovalKeepsOrder() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    #expect(throws: PersistFailure.self) {
      try SavedRestaurantOrderEditor.delete(
        order, in: context, persist: { _ in throw PersistFailure() })
    }
    #expect(try context.fetch(FetchDescriptor<SavedRestaurantOrder>()).map(\.id) == [order.id])
  }

  @Test("Invalid drafts are rejected with a clear reason")
  func validation() throws {
    let f = fixture()
    let context = try makeContext()
    let model = usualModel(f)
    #expect(throws: SavedRestaurantOrderEditor.EditorError.emptyName) {
      try SavedRestaurantOrderEditor.create(draft(model, name: "   "), in: context)
    }
    #expect(throws: SavedRestaurantOrderEditor.EditorError.invalidQuantity) {
      try SavedRestaurantOrderEditor.create(draft(model, quantity: 0), in: context)
    }
    #expect(throws: SavedRestaurantOrderEditor.EditorError.invalidQuantity) {
      try SavedRestaurantOrderEditor.create(draft(model, quantity: .nan), in: context)
    }
    #expect(throws: SavedRestaurantOrderEditor.EditorError.invalidNutrition) {
      try SavedRestaurantOrderEditor.create(
        draft(model, custom: MacroTotals(calories: -1, protein: 0, carbs: 0, fat: 0)), in: context)
    }
    #expect(throws: SavedRestaurantOrderEditor.EditorError.noSelections) {
      try SavedRestaurantOrderEditor.create(
        draft(BuildYourOwnViewModel(template: f.template)), in: context)
    }
    #expect(try context.fetchCount(FetchDescriptor<SavedRestaurantOrder>()) == 0)
  }

  // MARK: Missing options

  @Test("A removed optional choice is reported and the rest of the order is kept")
  func removedOptionalOption() throws {
    let f = fixture()
    let context = try makeContext()
    let custom = MacroTotals(calories: 700, protein: 75, carbs: 52, fat: 31)
    let order = try savedOrder(f, custom: custom, in: context)
    f.toppings.options.removeAll { $0.name == "Cheese" }

    let model = BuildYourOwnViewModel(template: f.template)
    let review = model.restore(order)
    #expect(
      review.issues == [
        .optionRemoved(optionName: "Cheese", categoryName: "Toppings"),
        .customNutritionCleared(calories: 700, protein: 75, carbs: 52, fat: 31),
      ])
    #expect(review.customTotals == nil)
    #expect(model.selectedOptions.map(\.name) == ["Burrito", "Chicken", "Lettuce"])
    #expect(model.doubledOptionIDs == [f.chicken.id])
    #expect(model.canAdd)
  }

  @Test("A removed required choice blocks logging until a replacement is picked")
  func removedRequiredOption() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    f.base.options.removeAll { $0.name == "Burrito" }

    let model = BuildYourOwnViewModel(template: f.template)
    let review = model.restore(order)
    // One message names the replacement; it is not repeated as "needs a choice".
    #expect(review.issues == [.optionRemoved(optionName: "Burrito", categoryName: "Entrée")])
    #expect(!model.canAdd)
    #expect(model.missingRequiredCategories.map(\.id) == [f.base.id])

    model.toggle(f.base.options[0], in: f.base)  // Bowl
    #expect(model.canAdd)
    #expect(model.selectedOptions.map(\.name) == ["Bowl", "Chicken", "Cheese", "Lettuce"])
  }

  @Test("A newly required step is reported")
  func newRequiredCategory() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let rice = BuildComponentCategory(
      name: "Rice", selectionType: .single, isRequired: true, sortOrder: 3)
    rice.options = [
      BuildComponentOption(name: "White Rice", calories: 210, protein: 4, carbs: 40, fat: 4)
    ]
    f.template.categories.append(rice)

    let model = BuildYourOwnViewModel(template: f.template)
    #expect(model.restore(order).issues == [.requiredChoiceMissing(categoryName: "Rice")])
    #expect(!model.canAdd)
  }

  @Test("An option moved to another step restores by its ID")
  func movedOptionRestoresByID() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let lettuce = f.lettuce
    f.toppings.options.removeAll { $0.id == lettuce.id }
    let greens = BuildComponentCategory(
      name: "Greens", selectionType: .multiple, isRequired: false, sortOrder: 3)
    greens.options = [lettuce]
    f.template.categories.append(greens)

    let model = BuildYourOwnViewModel(template: f.template)
    #expect(model.restore(order).issues.isEmpty)
    #expect(model.isSelected(lettuce, in: greens))
  }

  @Test("Unreadable saved choices ask the user to choose again")
  func unreadableSelections() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(
      f, custom: MacroTotals(calories: 1, protein: 1, carbs: 1, fat: 1), in: context)
    order.selectionsData = Data("not json".utf8)
    #expect(order.selections == nil)

    let model = BuildYourOwnViewModel(template: f.template)
    let review = model.restore(order)
    #expect(review.issues.first == .unreadableSelections)
    #expect(review.issues.contains(.requiredChoiceMissing(categoryName: "Entrée")))
    #expect(review.customTotals == nil)
    #expect(model.selections.isEmpty)
  }

  // MARK: Menu revision

  @Test("Changed menu nutrition asks for review and does not reuse a stale adjustment")
  func changedNutrition() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(
      f, custom: MacroTotals(calories: 700, protein: 75, carbs: 52, fat: 31), in: context)
    f.chicken.calories = 190

    let model = BuildYourOwnViewModel(template: f.template)
    let review = model.restore(order)
    #expect(
      review.issues == [
        .optionChanged(optionName: "Chicken"),
        .customNutritionCleared(calories: 700, protein: 75, carbs: 52, fat: 31),
      ])
    #expect(review.needsReview)
    #expect(review.customTotals == nil)
    // Totals use the current menu, with the saved double portion.
    #expect(model.totals.calories == 290 + 380 + 110 + 5)
  }

  @Test("Renamed options and menu items ask for review")
  func renamed() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    f.steak.name = "Carne Asada"  // Not in the order: no issue.
    f.chicken.name = "Grilled Chicken"
    f.template.name = "Entrée Builder"

    let review = BuildYourOwnViewModel(template: f.template).restore(order)
    #expect(
      review.issues == [
        .templateRenamed(from: "Build Your Own Entrée", to: "Entrée Builder"),
        .optionChanged(optionName: "Chicken"),
      ])
  }

  @Test("Re-saving after review clears the revision")
  func resaveClearsRevision() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    f.chicken.protein = 33

    let model = BuildYourOwnViewModel(template: f.template)
    #expect(model.restore(order).needsReview)
    try SavedRestaurantOrderEditor.update(order, with: draft(model), in: context)
    #expect(!BuildYourOwnViewModel(template: f.template).restore(order).needsReview)
  }

  @Test("Saved option values round-trip exactly, so fractions don't look like revisions")
  func fractionalValuesDoNotTriggerReview() throws {
    let f = fixture()
    f.lettuce.protein = 0.1 + 0.2
    f.cheese.fat = 1.0 / 3.0
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let reread = try #require(
      try ModelContext(context.container).fetch(FetchDescriptor<SavedRestaurantOrder>()).first)
    #expect(BuildYourOwnViewModel(template: f.template).restore(reread).issues.isEmpty)
    #expect(order.id == reread.id)
  }

  // MARK: Doubling constraints

  @Test("A double portion the menu no longer offers restores as regular")
  func doubleNoLongerSupported() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    f.chicken.supportsDouble = false

    let model = BuildYourOwnViewModel(template: f.template)
    let review = model.restore(order)
    #expect(review.issues == [.doubleUnavailable(optionName: "Chicken")])
    #expect(model.isSelected(f.chicken, in: f.protein))
    #expect(model.doubledOptionIDs.isEmpty)
    #expect(model.multiplier(for: f.chicken) == 1)
  }

  @Test("A stored double on an option that never supported it is not applied")
  func tamperedDoubleIgnored() throws {
    let f = fixture()
    let order = SavedRestaurantOrder(
      name: "Odd", templateID: f.template.id, templateName: f.template.name,
      restaurantName: nil, quantity: 1,
      selections: [
        SavedRestaurantOrderSelection(option: f.burrito, category: f.base, isDoubled: true)
      ],
      customTotals: nil)
    let model = BuildYourOwnViewModel(template: f.template)
    #expect(model.restore(order).issues == [.doubleUnavailable(optionName: "Burrito")])
    #expect(model.totals == MacroTotals(calories: 290, protein: 8, carbs: 50, fat: 9))
  }

  @Test("Drafts may double only options that support it")
  func draftRejectsUnsupportedDouble() throws {
    let f = fixture()
    let context = try makeContext()
    var bad = draft(usualModel(f))
    bad.selections[0].isDoubled = true  // Burrito
    #expect(throws: SavedRestaurantOrderEditor.EditorError.unsupportedDouble) {
      try SavedRestaurantOrderEditor.create(bad, in: context)
    }
  }

  @Test("Saved selections record exactly the doubled options")
  func exportedDoubles() {
    let f = fixture()
    let selections = usualModel(f).orderSelections
    #expect(selections.map(\.optionName) == ["Burrito", "Chicken", "Cheese", "Lettuce"])
    #expect(selections.filter(\.isDoubled).map(\.optionID) == [f.chicken.id])
    #expect(selections.allSatisfy { !$0.isDoubled || $0.supportsDouble })
  }

  @Test("A step that now allows one choice keeps the first saved choice")
  func multipleBecameSingle() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    f.toppings.selectionType = .single

    let model = BuildYourOwnViewModel(template: f.template)
    #expect(
      model.restore(order).issues == [
        .extraChoiceDropped(optionName: "Lettuce", categoryName: "Toppings")
      ])
    #expect(model.isSelected(f.cheese, in: f.toppings))
    #expect(!model.isSelected(f.lettuce, in: f.toppings))
  }

  @Test("Restoring replaces any choices already on screen")
  func restoreReplacesCurrentChoices() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    let model = BuildYourOwnViewModel(template: f.template)
    model.toggleDouble(f.steak, in: f.protein)
    model.restore(order)
    #expect(!model.isSelected(f.steak, in: f.protein))
    #expect(model.doubledOptionIDs == [f.chicken.id])
  }

  // MARK: Locale-safe amounts

  @Test("Quantity and adjustments are stored as numbers and shown in the user's locale")
  func localeSafeAmounts() throws {
    let f = fixture()
    let context = try makeContext()
    let german = Locale(identifier: "de_DE")
    let quantity = try #require(NutritionInput.quantity("1,5", locale: german))
    let custom = try #require(
      NutritionInput.totals(
        calories: "700,25", protein: "75,5", carbs: "52", fat: "31", locale: german))
    let order = try SavedRestaurantOrderEditor.create(
      draft(usualModel(f), quantity: quantity, custom: custom), in: context)
    #expect(order.quantity == 1.5)
    #expect(order.customCalories == 700.25)
    let review = BuildYourOwnViewModel(template: f.template).restore(order)
    #expect(NutritionInput.format(review.quantity, locale: german) == "1,5")
    #expect(
      NutritionInput.format(try #require(review.customTotals).calories, locale: german) == "700,25")
  }

  @Test("An invalid stored quantity is reported instead of used")
  func invalidStoredQuantity() throws {
    let f = fixture()
    let context = try makeContext()
    let order = try savedOrder(f, in: context)
    order.quantity = 0
    let review = BuildYourOwnViewModel(template: f.template).restore(order)
    #expect(review.quantity == 1)
    #expect(review.issues == [.invalidQuantity])
  }
}
