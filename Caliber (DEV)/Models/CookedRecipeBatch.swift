//
//  CookedRecipeBatch.swift
//  Caliber (DEV)
//

import Foundation
import SwiftData

/// How a cooked batch is divided. Both bases are entered by the user for this
/// cook; neither is inferred from ingredient weights or the saved recipe.
enum CookedBatchBasis: String, Codable, CaseIterable, Identifiable {
  case cookedGrams, portions

  var id: String { rawValue }
  var displayName: String {
    switch self {
    case .cookedGrams: "Measured cooked weight"
    case .portions: "Portion count"
    }
  }
  /// Short unit label used after amounts ("220 g", "1.5 portions").
  var unitLabel: String {
    switch self {
    case .cookedGrams: "g"
    case .portions: "portions"
    }
  }
}

/// One real cook of one complete saved recipe. Nutrition, the recipe name and
/// the division basis are frozen when the batch starts, so later recipe edits,
/// recipe deletion, or edited diary macros never change what this batch holds.
///
/// Eaten amounts are not stored here; they are the sum of linked
/// `DiaryEntry.quantity` values (`DiaryEntry.cookedBatchID`). Shared and
/// discarded amounts are recorded here, independently from the diary.
@Model
final class CookedRecipeBatch {
  var id: UUID
  var createdAt: Date
  /// The saved recipe this batch came from. A plain ID, not a relationship, so
  /// deleting the recipe leaves the batch intact.
  var recipeID: UUID?
  var recipeName: String
  var basis: CookedBatchBasis = CookedBatchBasis.portions
  /// Measured cooked grams, or the explicit number of portions.
  var basisTotal: Double
  /// Whole-batch nutrition of the complete recipe at creation.
  var calories: Double
  var proteinGrams: Double
  var carbGrams: Double
  var fatGrams: Double
  /// Amounts (in basis units) the user gave away or threw out.
  var sharedAmount: Double = 0
  var discardedAmount: Double = 0
  /// Set when the user finishes the batch; reversible.
  var finishedAt: Date? = nil

  init(
    recipeID: UUID?, recipeName: String, basis: CookedBatchBasis, basisTotal: Double,
    totals: MacroTotals, createdAt: Date = .now
  ) {
    self.id = UUID()
    self.createdAt = createdAt
    self.recipeID = recipeID
    self.recipeName = recipeName
    self.basis = basis
    self.basisTotal = basisTotal
    self.calories = totals.calories
    self.proteinGrams = totals.protein
    self.carbGrams = totals.carbs
    self.fatGrams = totals.fat
  }

  var totals: MacroTotals {
    MacroTotals(calories: calories, protein: proteinGrams, carbs: carbGrams, fat: fatGrams)
  }

  /// Nutrition for one gram or one portion of this batch.
  var perUnit: MacroTotals {
    MacroTotals(
      calories: calories / basisTotal, protein: proteinGrams / basisTotal,
      carbs: carbGrams / basisTotal, fat: fatGrams / basisTotal)
  }
}
