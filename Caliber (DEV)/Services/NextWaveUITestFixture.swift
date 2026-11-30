#if DEBUG
  import Foundation
  import SwiftData

  /// Test-only saved choices for comparing and tracking fictional food.
  @MainActor enum NextWaveUITestFixture {
    static func seed(in context: ModelContext, priorCookedBatch: Bool = false) throws {
      let recipe = try RecipeEditor.save(
        name: "Fictional chicken and rice",
        ingredients: [
          RecipeIngredientDraft(
            name: "Fictional plate", servingDescription: "1 plate",
            totals: MacroTotals(calories: 400, protein: 40, carbs: 35, fat: 12),
            quantity: 2)
        ], servings: 2, cookedYieldGrams: 400, rawBatchGrams: nil, in: context)

      if priorCookedBatch {
        // Start the repeat-logging task on the day following the first serving.
        let now = Date.now
        let yesterday =
          Calendar.current.date(byAdding: .day, value: -1, to: now)
          ?? now.addingTimeInterval(-86_400)
        let batch = try CookedRecipeBatchEditor.start(
          from: recipe, basis: .cookedGrams, total: 880, createdAt: yesterday, in: context)
        try CookedRecipeBatchEditor.log(
          amount: 220, from: batch, date: yesterday, mealType: .dinner, in: context)
        try CookedRecipeBatchEditor.record(shared: 100, discarded: 0, for: batch, in: context)
        // An empty newer batch must not replace the useful shortcut.
        let empty = try CookedRecipeBatchEditor.start(
          from: recipe, basis: .cookedGrams, total: 40, createdAt: now, in: context)
        try CookedRecipeBatchEditor.record(shared: 40, discarded: 0, for: empty, in: context)
      }

      let template = BuildableItemTemplate(name: "Fictional build")
      let category = BuildComponentCategory(
        name: "Protein", selectionType: .single, isRequired: true, sortOrder: 0)
      let option = BuildComponentOption(
        name: "Fictional chicken", calories: 240, protein: 30, carbs: 8, fat: 10,
        supportsDouble: true)
      context.insert(template)
      template.categories = [category]
      category.options = [option]
      try SavedRestaurantOrderEditor.create(
        SavedRestaurantOrderDraft(
          name: "Fictional takeout", templateID: template.id, templateName: template.name,
          restaurantName: nil, quantity: 1,
          selections: [
            SavedRestaurantOrderSelection(option: option, category: category, isDoubled: true)
          ], customTotals: nil),
        in: context)
    }
  }
#endif
