import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

private struct CookedBatchDiskFailure: Error {}

@MainActor
private func cookedBatchFixture() throws -> (ModelContainer, ModelContext, SavedMeal) {
  let schema = Schema([
    FoodItem.self, Restaurant.self, MenuItem.self, MenuItemModifier.self,
    BuildableItemTemplate.self, BuildComponentCategory.self, BuildComponentOption.self,
    SavedMeal.self, SavedMealItem.self, DiaryEntry.self, WeightEntry.self,
    ProgressEntry.self, ProgressPhoto.self, Note.self, UserProfile.self,
    CookedRecipeBatch.self,
  ])
  let container = try ModelContainer(
    for: schema,
    configurations: [
      ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    ])
  let context = ModelContext(container)
  context.autosaveEnabled = false
  let meal = try RecipeEditor.save(
    name: "Turkey chili",
    ingredients: [
      RecipeIngredientDraft(
        id: UUID(), name: "Ground turkey", servingDescription: "100 g raw",
        totals: MacroTotals(calories: 350.125, protein: 30.25, carbs: 0.5, fat: 11.125),
        quantity: 2, sourceType: .generic),
      RecipeIngredientDraft(
        id: UUID(), name: "Black beans", servingDescription: "1 can",
        totals: MacroTotals(calories: 120, protein: 10, carbs: 40.5, fat: 3),
        quantity: 1.5, sourceType: .generic),
    ],
    servings: 4, cookedYieldGrams: 700, rawBatchGrams: nil, in: context)
  return (container, context, meal)
}

/// Ingredient quantity times its basis, summed. Every value is exactly representable.
@MainActor private var cookedRecipeTotals: MacroTotals {
  MacroTotals(
    calories: 350.125 * 2 + 120 * 1.5, protein: 30.25 * 2 + 10 * 1.5,
    carbs: 0.5 * 2 + 40.5 * 1.5, fat: 11.125 * 2 + 3 * 1.5)
}

@MainActor
private func entries(_ context: ModelContext) throws -> [DiaryEntry] {
  try context.fetch(FetchDescriptor<DiaryEntry>())
}

@MainActor @Test func gramBatchFreezesProvenanceAndScalesExactly() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let created = Date(timeIntervalSince1970: 1_800_000_000)
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, createdAt: created, in: context)
  #expect(batch.totals == cookedRecipeTotals)
  let recipeTotals = try RecipeEditor.batch(for: meal).totals
  #expect(batch.totals == recipeTotals)
  #expect(batch.recipeID == meal.id && batch.recipeName == "Turkey chili")
  #expect(batch.basis == .cookedGrams && batch.basisTotal == 880 && batch.createdAt == created)
  // The recipe's saved 700 g yield is never used for a new cook.
  #expect(batch.basisTotal != meal.cookedYieldGrams)

  let day = Date(timeIntervalSince1970: 1_800_086_400)
  let entry = try CookedRecipeBatchEditor.log(
    amount: 220, from: batch, date: day, mealType: .dinner, in: context)
  #expect(entry.cookedBatchID == batch.id && entry.quantity == 220)
  #expect(entry.date == day && entry.mealType == .dinner)
  let food = try #require(entry.foodItem)
  #expect(food.name == "Turkey chili" && !food.isSavedToLibrary)
  #expect(food.calories == cookedRecipeTotals.calories / 880)
  #expect(entry.calories == (cookedRecipeTotals.calories / 880) * 220)
  #expect(entry.protein == (cookedRecipeTotals.protein / 880) * 220)
  #expect(entry.carbs == (cookedRecipeTotals.carbs / 880) * 220)
  #expect(entry.fat == (cookedRecipeTotals.fat / 880) * 220)
  #expect(abs(entry.calories - cookedRecipeTotals.calories / 4) < 1e-9)
  #expect(abs(entry.protein - cookedRecipeTotals.protein / 4) < 1e-12)

  let usage = try CookedRecipeBatchEditor.usage(for: batch, in: context)
  #expect(usage.eaten == 220 && usage.remaining == 660 && usage.excess == 0)
}

@MainActor @Test func portionBatchLogsOneOffQuantityExactly() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .portions, total: 4, in: context)
  let entry = try CookedRecipeBatchEditor.log(
    amount: 1.5, from: batch, date: .now, mealType: .lunch, in: context)
  #expect(entry.foodItem?.calories == cookedRecipeTotals.calories / 4)
  #expect(entry.calories == cookedRecipeTotals.calories / 4 * 1.5)
  #expect(batch.basisTotal == 4 && meal.servings == 4)
  #expect(try CookedRecipeBatchEditor.usage(for: batch, in: context).remaining == 2.5)
}

@MainActor @Test func recipeEditsAndDeletionLeaveBatchBasisIntact() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 100, from: batch, date: .now, mealType: .lunch, in: context)
  try RecipeEditor.save(
    meal: meal, name: "Renamed chili",
    ingredients: [
      RecipeIngredientDraft(
        id: UUID(), name: "Lentils", servingDescription: "1 cup",
        totals: MacroTotals(calories: 230, protein: 18, carbs: 40, fat: 1),
        quantity: 1, sourceType: .generic)
    ],
    servings: 2, cookedYieldGrams: nil, rawBatchGrams: nil, in: context)
  #expect(batch.totals == cookedRecipeTotals && batch.recipeName == "Turkey chili")
  try RecipeEditor.delete(meal: meal, in: context)
  let kept = try #require(context.fetch(FetchDescriptor<CookedRecipeBatch>()).first)
  #expect(kept.id == batch.id && kept.totals == cookedRecipeTotals && kept.basisTotal == 880)
  #expect(try CookedRecipeBatchEditor.usage(for: kept, in: context).remaining == 780)
  // Logging still works from a batch whose recipe is gone.
  try CookedRecipeBatchEditor.log(
    amount: 80, from: kept, date: .now, mealType: .dinner, in: context)
  #expect(try CookedRecipeBatchEditor.usage(for: kept, in: context).remaining == 700)
}

@MainActor @Test func separateBatchesOfOneRecipeStayIndependent() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let first = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  let second = try CookedRecipeBatchEditor.start(
    from: meal, basis: .portions, total: 5, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 220, from: first, date: .now, mealType: .lunch, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 2, from: second, date: .now, mealType: .dinner, in: context)
  let all = try entries(context)
  #expect(CookedRecipeBatchEditor.usage(for: first, entries: all).eaten == 220)
  #expect(CookedRecipeBatchEditor.usage(for: second, entries: all).eaten == 2)
  let fromSecond = try #require(all.first(where: { $0.cookedBatchID == second.id }))
  #expect(fromSecond.calories == cookedRecipeTotals.calories / 5 * 2)
}

@MainActor @Test func invalidInputAndNewOverUseAreRejectedWithoutWrites() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  for total: Double in [0, -1, .nan, .infinity] {
    #expect(throws: CookedRecipeBatchEditor.BatchError.invalidBasis) {
      try CookedRecipeBatchEditor.start(from: meal, basis: .portions, total: total, in: context)
    }
  }
  #expect(try context.fetch(FetchDescriptor<CookedRecipeBatch>()).isEmpty)
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  for amount: Double in [0, -5, .nan] {
    #expect(throws: CookedRecipeBatchEditor.BatchError.invalidAmount) {
      try CookedRecipeBatchEditor.log(
        amount: amount, from: batch, date: .now, mealType: .lunch, in: context)
    }
  }
  try CookedRecipeBatchEditor.record(shared: 200, discarded: 80, for: batch, in: context)
  #expect(throws: CookedRecipeBatchEditor.BatchError.overUse(available: 600, unit: "g")) {
    try CookedRecipeBatchEditor.log(
      amount: 600.5, from: batch, date: .now, mealType: .lunch, in: context)
  }
  try CookedRecipeBatchEditor.log(
    amount: 600, from: batch, date: .now, mealType: .lunch, in: context)
  #expect(throws: CookedRecipeBatchEditor.BatchError.overUse(available: 280, unit: "g")) {
    try CookedRecipeBatchEditor.record(shared: 201, discarded: 80, for: batch, in: context)
  }
  #expect(throws: CookedRecipeBatchEditor.BatchError.invalidAmount) {
    try CookedRecipeBatchEditor.record(shared: -1, discarded: 0, for: batch, in: context)
  }
  #expect(batch.sharedAmount == 200 && batch.discardedAmount == 80)
  #expect(try entries(context).count == 1)
  let usage = try CookedRecipeBatchEditor.usage(for: batch, in: context)
  #expect(usage.remaining == 0 && usage.excess == 0)
  // A finished batch cannot be logged from until it is reopened.
  try CookedRecipeBatchEditor.record(shared: 100, discarded: 80, for: batch, in: context)
  try CookedRecipeBatchEditor.setFinished(true, batch: batch, in: context)
  #expect(throws: CookedRecipeBatchEditor.BatchError.finished) {
    try CookedRecipeBatchEditor.log(
      amount: 1, from: batch, date: .now, mealType: .lunch, in: context)
  }
  try CookedRecipeBatchEditor.setFinished(false, batch: batch, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 100, from: batch, date: .now, mealType: .lunch, in: context)
}

@MainActor @Test func diaryEditsAndDeletionReconcileTheLinkedBatch() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  let other = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  let entry = try CookedRecipeBatchEditor.log(
    amount: 220, from: batch, date: .now, mealType: .lunch, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 600, from: batch, date: .now, mealType: .dinner, in: context)
  let perGram = try #require(entry.foodItem).calories

  // Lower the serving and edit its historical macros: the link and basis survive.
  try DiaryEntryEditor.save(
    entry: entry, name: "Chili (edited)",
    totals: MacroTotals(calories: 2, protein: 0.1, carbs: 0.1, fat: 0.05),
    quantity: 200, mealType: .snack, date: .now, in: context)
  #expect(entry.cookedBatchID == batch.id && entry.foodItem?.calories == 2)
  #expect(batch.totals == cookedRecipeTotals && batch.perUnit.calories == perGram)
  #expect(try CookedRecipeBatchEditor.usage(for: batch, in: context).remaining == 80)
  #expect(try CookedRecipeBatchEditor.usage(for: other, in: context).remaining == 880)

  // Raising past what is left is rejected and the entry stays as it was.
  #expect(throws: CookedRecipeBatchEditor.BatchError.overUse(available: 280, unit: "g")) {
    try DiaryEntryEditor.save(
      entry: entry, name: "Chili (edited)",
      totals: MacroTotals(calories: 2, protein: 0.1, carbs: 0.1, fat: 0.05),
      quantity: 281, mealType: .snack, date: .now, in: context)
  }
  #expect(entry.quantity == 200 && entry.mealType == .snack)
  try DiaryEntryEditor.save(
    entry: entry, name: "Chili (edited)",
    totals: MacroTotals(calories: 2, protein: 0.1, carbs: 0.1, fat: 0.05),
    quantity: 280, mealType: .snack, date: .now, in: context)
  #expect(try CookedRecipeBatchEditor.usage(for: batch, in: context).remaining == 0)

  context.delete(entry)
  try context.save()
  let usage = try CookedRecipeBatchEditor.usage(for: batch, in: context)
  #expect(usage.eaten == 600 && usage.remaining == 280)
  #expect(try CookedRecipeBatchEditor.usage(for: other, in: context).eaten == 0)
}

@MainActor @Test func legacyExcessIsReportedAndCanOnlyBeCorrectedDownward() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .portions, total: 4, in: context)
  try CookedRecipeBatchEditor.log(
    amount: 3, from: batch, date: .now, mealType: .lunch, in: context)
  // Simulate an older or out-of-band edit that overfilled the batch.
  batch.sharedAmount = 2
  try context.save()
  var usage = try CookedRecipeBatchEditor.usage(for: batch, in: context)
  #expect(usage.remaining == 0 && usage.excess == 1)
  #expect(
    CookedBatchText.summary(batch, usage, locale: Locale(identifier: "en_US")).hasPrefix(
      "Over by 1 portions"))
  // Lowering while still over is allowed; raising is not.
  try CookedRecipeBatchEditor.record(shared: 1.5, discarded: 0, for: batch, in: context)
  #expect(throws: CookedRecipeBatchEditor.BatchError.overUse(available: 1, unit: "portions")) {
    try CookedRecipeBatchEditor.record(shared: 1.5, discarded: 0.5, for: batch, in: context)
  }
  // A linked serving whose batch no longer exists can still be edited.
  usage = try CookedRecipeBatchEditor.usage(for: batch, in: context)
  #expect(usage.shared == 1.5 && usage.excess == 0.5)
  // A linked serving whose batch no longer exists can still be edited, and keeps its link.
  let orphan = try #require(entries(context).first)
  let batchID = batch.id
  context.delete(batch)
  try context.save()
  try DiaryEntryEditor.save(
    entry: orphan, name: "Turkey chili",
    totals: MacroTotals(calories: 1, protein: 1, carbs: 1, fat: 1),
    quantity: 10, mealType: .lunch, date: .now, in: context)
  #expect(orphan.quantity == 10 && orphan.cookedBatchID == batchID)
}

@MainActor @Test func failedWritesUndoOnlyTheirOwnChange() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  let fail: (ModelContext) throws -> Void = { _ in throw CookedBatchDiskFailure() }
  let unrelated = FoodItem(
    name: "Unsaved other work", calories: 1, proteinGrams: 0, carbGrams: 0, fatGrams: 0,
    servingDescription: "1")
  context.insert(unrelated)
  meal.name = "Pending rename"

  #expect(throws: CookedBatchDiskFailure.self) {
    try CookedRecipeBatchEditor.start(
      from: meal, basis: .cookedGrams, total: 880, in: context, persist: fail)
  }
  #expect(try context.fetch(FetchDescriptor<CookedRecipeBatch>()).isEmpty)
  #expect(context.insertedModelsArray.contains(where: { ($0 as? FoodItem)?.id == unrelated.id }))
  #expect(meal.name == "Pending rename")

  let batch = try CookedRecipeBatchEditor.start(
    from: meal, basis: .cookedGrams, total: 880, in: context)
  #expect(batch.recipeName == "Pending rename")
  let before = try entries(context).count
  let unrelatedTwo = FoodItem(
    name: "Second unsaved work", calories: 1, proteinGrams: 0, carbGrams: 0, fatGrams: 0,
    servingDescription: "1")
  context.insert(unrelatedTwo)
  #expect(throws: CookedBatchDiskFailure.self) {
    try CookedRecipeBatchEditor.log(
      amount: 220, from: batch, date: .now, mealType: .lunch, in: context, persist: fail)
  }
  #expect(try entries(context).count == before)
  #expect(
    context.insertedModelsArray.contains(where: { ($0 as? FoodItem)?.id == unrelatedTwo.id }))
  #expect(try CookedRecipeBatchEditor.usage(for: batch, in: context).remaining == 880)

  #expect(throws: CookedBatchDiskFailure.self) {
    try CookedRecipeBatchEditor.record(
      shared: 100, discarded: 50, for: batch, in: context, persist: fail)
  }
  #expect(batch.sharedAmount == 0 && batch.discardedAmount == 0)
  #expect(throws: CookedBatchDiskFailure.self) {
    try CookedRecipeBatchEditor.setFinished(true, batch: batch, in: context, persist: fail)
  }
  #expect(batch.finishedAt == nil)

  let entry = try CookedRecipeBatchEditor.log(
    amount: 220, from: batch, date: .now, mealType: .lunch, in: context)
  #expect(throws: CookedBatchDiskFailure.self) {
    try DiaryEntryEditor.save(
      entry: entry, name: "Edited", totals: MacroTotals(calories: 1, protein: 1, carbs: 1, fat: 1),
      quantity: 100, mealType: .dinner, date: .now, in: context, persist: fail)
  }
  #expect(entry.quantity == 220 && entry.cookedBatchID == batch.id)
}

@MainActor @Test func recipeNeedingReviewCannotStartABatch() throws {
  let (container, context, meal) = try cookedBatchFixture()
  _ = container
  meal.items.first?.foodItem = nil
  #expect(throws: RecipeEditor.InputError.self) {
    try CookedRecipeBatchEditor.start(from: meal, basis: .portions, total: 4, in: context)
  }
  #expect(try context.fetch(FetchDescriptor<CookedRecipeBatch>()).isEmpty)
}
