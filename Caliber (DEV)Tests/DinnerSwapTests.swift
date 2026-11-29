import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@MainActor
struct DinnerSwapTests {
  private let day = Date(timeIntervalSince1970: 1_795_900_000)
  private let calendar = Calendar(identifier: .gregorian)
  private let locale = Locale(identifier: "en_US")

  @Test func planAndSwapHaveNoDiaryEffectUntilOneCandidateIsLogged() throws {
    let store = try makeStore()
    let context = store.mainContext
    let meal = try makeRecipe(in: context)
    let recipe = try DinnerSwapEditor.resolve(
      DinnerChoice(source: .recipe(meal.id), amount: 150, recipeUnit: .cookedGrams),
      meals: [meal], orders: [], templates: [], locale: locale)
    let (order, template, _) = try makeOrder(in: context)
    let takeout = try DinnerSwapEditor.resolve(
      DinnerChoice(source: .restaurantOrder(order.id), amount: 1.25, recipeUnit: .servings),
      meals: [], orders: [order], templates: [template], locale: locale)
    #expect(recipe.totals.calories == 300)
    #expect(takeout.totals.calories == 500)

    try DinnerSwapEditor.save(
      recipe, date: day, calendar: calendar, locale: locale, logDinner: false, in: context)
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
    #expect(try context.fetch(FetchDescriptor<DinnerSwapPlan>()).first?.selection == recipe)
    try DinnerSwapEditor.save(
      takeout, date: day, calendar: calendar, locale: locale, logDinner: true, in: context)

    let reader = ModelContext(store)
    let confirmed = try #require(try reader.fetch(FetchDescriptor<DinnerSwapPlan>()).first)
    let dinner = try #require(try reader.fetch(FetchDescriptor<DiaryEntry>()).first)
    #expect(confirmed.selection == takeout)
    #expect(confirmed.confirmedEntryID == dinner.id)
    #expect(dinner.mealType == .dinner && dinner.calories == 500)
    #expect(dinner.foodItem?.servingDescription == "1.25 items")
    #expect(throws: DinnerSwapEditor.Issue.alreadyLogged) {
      try DinnerSwapEditor.save(
        takeout, date: day, calendar: calendar, locale: locale, logDinner: true, in: context)
    }
    #expect(try reader.fetchCount(FetchDescriptor<DiaryEntry>()) == 1)
  }

  @Test func menuChangesRequireReviewAndFailedWriteKeepsExistingPlan() throws {
    enum Failure: Error { case refused }
    let store = try makeStore()
    let context = store.mainContext
    let meal = try makeRecipe(in: context)
    let recipe = try DinnerSwapEditor.resolve(
      DinnerChoice(source: .recipe(meal.id), amount: 1, recipeUnit: .servings),
      meals: [meal], orders: [], templates: [], locale: locale)
    let (order, template, option) = try makeOrder(in: context)
    let choice = DinnerChoice(source: .restaurantOrder(order.id), amount: 1, recipeUnit: .servings)
    let takeout = try DinnerSwapEditor.resolve(
      choice, meals: [], orders: [order], templates: [template], locale: locale)
    try DinnerSwapEditor.save(
      recipe, date: day, calendar: calendar, locale: locale, logDinner: false, in: context)
    #expect(throws: Failure.refused) {
      try DinnerSwapEditor.save(
        takeout, date: day, calendar: calendar, locale: locale, logDinner: true, in: context,
        persist: { _ in throw Failure.refused })
    }
    #expect(try context.fetch(FetchDescriptor<DinnerSwapPlan>()).first?.selection == recipe)
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
    option.calories = 250
    #expect(throws: DinnerSwapEditor.Issue.menuReviewRequired) {
      try DinnerSwapEditor.save(
        takeout, date: day, calendar: calendar, locale: locale, logDinner: true, in: context)
    }
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
  }

  @Test func clearingOneDateLeavesOtherDatesAndTheirMealsIntact() throws {
    let store = try makeStore()
    let context = store.mainContext
    let meal = try makeRecipe(in: context)
    let snapshot = try DinnerSwapEditor.resolve(
      DinnerChoice(source: .recipe(meal.id), amount: 1, recipeUnit: .servings),
      meals: [meal], orders: [], templates: [], locale: locale)
    let later = try #require(calendar.date(byAdding: .day, value: 1, to: day))
    try DinnerSwapEditor.save(
      snapshot, date: day, calendar: calendar, locale: locale, logDinner: false, in: context)
    try DinnerSwapEditor.save(
      snapshot, date: later, calendar: calendar, locale: locale, logDinner: true, in: context)
    let plans = try context.fetch(FetchDescriptor<DinnerSwapPlan>())
    let original = try #require(
      plans.first { $0.dayKey == TrainingDayPlan.dayKey(for: day, calendar: calendar) })
    try DinnerSwapEditor.clear(original, in: context)
    #expect(original.selection == nil)
    #expect(plans.filter { $0.selection == snapshot }.count == 1)
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 1)
  }

  private func makeStore() throws -> ModelContainer {
    let schema = Schema([
      DinnerSwapPlan.self, FoodItem.self, DiaryEntry.self, SavedMeal.self, SavedMealItem.self,
      SavedRestaurantOrder.self, Restaurant.self, BuildableItemTemplate.self,
    ])
    return try ModelContainer(
      for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
  }

  private func makeRecipe(in context: ModelContext) throws -> SavedMeal {
    try RecipeEditor.save(
      name: "Fictional chicken and rice",
      ingredients: [
        RecipeIngredientDraft(
          name: "Fictional portion", servingDescription: "1 plate",
          totals: MacroTotals(calories: 400, protein: 40, carbs: 35, fat: 10), quantity: 2,
          sourceType: .generic)
      ], servings: 2, cookedYieldGrams: 400, rawBatchGrams: nil, in: context)
  }

  private func makeOrder(
    in context: ModelContext
  ) throws -> (SavedRestaurantOrder, BuildableItemTemplate, BuildComponentOption) {
    let template = BuildableItemTemplate(name: "Fictional build")
    let category = BuildComponentCategory(
      name: "Protein", selectionType: .single, isRequired: true, sortOrder: 0)
    let option = BuildComponentOption(
      name: "Fictional chicken", calories: 200, protein: 30, carbs: 3, fat: 6, supportsDouble: true)
    context.insert(template)
    template.categories = [category]
    category.options = [option]
    let order = try SavedRestaurantOrderEditor.create(
      SavedRestaurantOrderDraft(
        name: "Fictional takeout", templateID: template.id, templateName: template.name,
        restaurantName: nil, quantity: 1,
        selections: [
          SavedRestaurantOrderSelection(option: option, category: category, isDoubled: true)
        ],
        customTotals: nil),
      in: context)
    return (order, template, option)
  }
}
