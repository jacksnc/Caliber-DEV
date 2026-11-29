import Foundation
import SwiftData

/// What has happened to one cooked batch, in its basis units. `eaten` always
/// comes from the linked diary entries, so editing or deleting a serving in the
/// diary reconciles the batch without a second counter that could drift.
nonisolated struct CookedBatchUsage: Equatable {
  let total: Double
  let eaten: Double
  let shared: Double
  let discarded: Double

  var used: Double { eaten + shared + discarded }
  var remaining: Double { max(0, total - used) }
  /// Use beyond the batch. Only reachable through older or out-of-band edits;
  /// the editor rejects new over-use.
  var excess: Double { Self.exceeds(used, total) ? used - total : 0 }

  /// Relative tolerance for floating-point sums of user-entered amounts.
  static func exceeds(_ used: Double, _ total: Double) -> Bool {
    used > total + total * 1e-9
  }
}

nonisolated enum CookedBatchError: LocalizedError, Equatable {
  case invalidBasis
  case invalidAmount
  case finished
  case overUse(available: Double, unit: String)

  var errorDescription: String? {
    switch self {
    case .invalidBasis:
      "Enter the measured cooked weight or the number of portions as a number greater than zero."
    case .invalidAmount:
      "Enter an amount greater than zero, and shared or discarded amounts of zero or more."
    case .finished:
      "This batch is finished. Reopen it before logging from it."
    case .overUse(let available, let unit):
      "Only \(available.formatted(.number.precision(.fractionLength(0...2)))) \(unit) of this batch is left. Lower the amount or correct the shared and discarded amounts."
    }
  }
}

/// Starts cooked batches, logs servings from them, and records shared or
/// discarded amounts. Every write is validated first and undone on its own if
/// the save fails, so unrelated pending edits in the shared context survive.
@MainActor
enum CookedRecipeBatchEditor {
  typealias BatchError = CookedBatchError

  static func exceeds(_ used: Double, _ total: Double) -> Bool {
    CookedBatchUsage.exceeds(used, total)
  }

  // MARK: Reading

  static func linkedEntries(for batch: CookedRecipeBatch, in context: ModelContext) throws
    -> [DiaryEntry]
  {
    let batchID: UUID? = batch.id
    return try context.fetch(
      FetchDescriptor<DiaryEntry>(predicate: #Predicate { $0.cookedBatchID == batchID }))
  }

  /// Pure tally; `entries` may include entries from other batches.
  static func usage(for batch: CookedRecipeBatch, entries: [DiaryEntry]) -> CookedBatchUsage {
    let batchID = batch.id
    let eaten = entries.reduce(0.0) { $1.cookedBatchID == batchID ? $0 + $1.quantity : $0 }
    return CookedBatchUsage(
      total: batch.basisTotal, eaten: eaten, shared: batch.sharedAmount,
      discarded: batch.discardedAmount)
  }

  static func usage(for batch: CookedRecipeBatch, in context: ModelContext) throws
    -> CookedBatchUsage
  {
    usage(for: batch, entries: try linkedEntries(for: batch, in: context))
  }

  // MARK: Writing

  /// Freezes the whole saved recipe's current nutrition, its name, and the
  /// user's measured cooked weight or portion count for this cook.
  @discardableResult
  static func start(
    from meal: SavedMeal, basis: CookedBatchBasis, total: Double, createdAt: Date = .now,
    in context: ModelContext, persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws -> CookedRecipeBatch {
    guard total.isFinite, total > 0 else { throw BatchError.invalidBasis }
    let nutrition = try RecipeEditor.batch(for: meal).totals
    let name = meal.name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty else { throw RecipeEditor.InputError.invalidName }
    let batch = CookedRecipeBatch(
      recipeID: meal.id, recipeName: name, basis: basis, basisTotal: total,
      totals: nutrition, createdAt: createdAt)
    guard batch.perUnit.isValid else { throw RecipeBatchNutritionError.unrepresentableResult }
    context.insert(batch)
    do {
      try persist(context)
      return batch
    } catch {
      context.delete(batch)
      throw error
    }
  }

  /// Logs one independent food snapshot (one gram or one portion of this batch)
  /// with `quantity` equal to the amount taken, linked back to the batch.
  @discardableResult
  static func log(
    amount: Double, from batch: CookedRecipeBatch, date: Date, mealType: MealType,
    in context: ModelContext, persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws -> DiaryEntry {
    guard batch.finishedAt == nil else { throw BatchError.finished }
    guard amount.isFinite, amount > 0, date.timeIntervalSinceReferenceDate.isFinite else {
      throw BatchError.invalidAmount
    }
    let perUnit = batch.perUnit
    guard perUnit.isValid, perUnit.scaled(by: amount).isValid else {
      throw RecipeBatchNutritionError.unrepresentableResult
    }
    let current = try Self.usage(for: batch, in: context)
    guard !exceeds(current.used + amount, current.total) else {
      throw BatchError.overUse(available: current.remaining, unit: batch.basis.unitLabel)
    }
    let food = FoodItem(
      name: batch.recipeName, calories: perUnit.calories, proteinGrams: perUnit.protein,
      carbGrams: perUnit.carbs, fatGrams: perUnit.fat,
      servingDescription: servingDescription(for: batch))
    let entry = DiaryEntry(date: date, mealType: mealType, foodItem: food, quantity: amount)
    entry.cookedBatchID = batch.id
    context.insert(food)
    context.insert(entry)
    do {
      try persist(context)
      return entry
    } catch {
      context.delete(entry)
      context.delete(food)
      throw error
    }
  }

  /// Sets the shared and discarded totals. Lowering either is always allowed,
  /// so existing excess can be corrected; raising them past the batch is not.
  static func record(
    shared: Double, discarded: Double, for batch: CookedRecipeBatch,
    in context: ModelContext, persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    guard shared.isFinite, shared >= 0, discarded.isFinite, discarded >= 0 else {
      throw BatchError.invalidAmount
    }
    let oldShared = batch.sharedAmount
    let oldDiscarded = batch.discardedAmount
    let current = try Self.usage(for: batch, in: context)
    let raises = shared > oldShared || discarded > oldDiscarded
    if raises, exceeds(current.eaten + shared + discarded, current.total) {
      throw BatchError.overUse(
        available: max(0, current.total - current.eaten), unit: batch.basis.unitLabel)
    }
    batch.sharedAmount = shared
    batch.discardedAmount = discarded
    do { try persist(context) } catch {
      batch.sharedAmount = oldShared
      batch.discardedAmount = oldDiscarded
      throw error
    }
  }

  static func setFinished(
    _ finished: Bool, batch: CookedRecipeBatch, at date: Date = .now,
    in context: ModelContext, persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    let old = batch.finishedAt
    batch.finishedAt = finished ? date : nil
    do { try persist(context) } catch {
      batch.finishedAt = old
      throw error
    }
  }

  /// Called by `DiaryEntryEditor` before a quantity change. Raising a linked
  /// serving past what is left is rejected; lowering it, or editing a serving
  /// whose batch no longer exists, is always allowed.
  static func validateQuantityChange(
    of entry: DiaryEntry, to quantity: Double, in context: ModelContext
  ) throws {
    guard let batchID = entry.cookedBatchID, quantity > entry.quantity else { return }
    var descriptor = FetchDescriptor<CookedRecipeBatch>(
      predicate: #Predicate { $0.id == batchID })
    descriptor.fetchLimit = 1
    guard let batch = try context.fetch(descriptor).first else { return }
    let current = try Self.usage(for: batch, in: context)
    let others = current.used - entry.quantity
    if exceeds(others + quantity, current.total) {
      throw BatchError.overUse(
        available: max(0, current.total - others), unit: batch.basis.unitLabel)
    }
  }

  static func servingDescription(for batch: CookedRecipeBatch) -> String {
    let started = batch.createdAt.formatted(date: .abbreviated, time: .omitted)
    let total = NutritionInput.format(batch.basisTotal, locale: Locale(identifier: "en_US"))
    switch batch.basis {
    case .cookedGrams:
      return "1 g cooked · \(total) g batch started \(started)"
    case .portions:
      return "1 portion · \(total)-portion batch started \(started)"
    }
  }
}
