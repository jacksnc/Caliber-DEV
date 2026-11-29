import CaliberCore
import Foundation
import SwiftData

/// A reusable plan (keyed by kind) or a copy pinned to a local calendar date.
@Model
final class TrainingDayPlan {
  enum Kind: String, CaseIterable, Identifiable {
    case lifting, rest

    var id: String { rawValue }
    var title: String { self == .lifting ? "Lifting day" : "Rest day" }
  }

  @Attribute(.unique) var key: String
  var kindRawValue: String
  var calories: Double
  var protein: Double
  var carbs: Double
  var fat: Double

  init(key: String, kind: Kind, targets: MacroTotals) {
    self.key = key
    kindRawValue = kind.rawValue
    calories = targets.calories
    protein = targets.protein
    carbs = targets.carbs
    fat = targets.fat
  }

  var kind: Kind? { Kind(rawValue: kindRawValue) }

  var targets: MacroTotals {
    get { MacroTotals(calories: calories, protein: protein, carbs: carbs, fat: fat) }
    set {
      calories = newValue.calories
      protein = newValue.protein
      carbs = newValue.carbs
      fat = newValue.fat
    }
  }

  static func templateKey(for kind: Kind) -> String { "template-\(kind.rawValue)" }

  static func dayKey(for date: Date, calendar: Calendar) -> String {
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    return "day-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
  }
}

@MainActor
enum TrainingDayPlanEditor {
  /// Update the reusable template and the selected date together. Other dates keep their copies.
  static func save(
    kind: TrainingDayPlan.Kind, targets: MacroTotals, date: Date, calendar: Calendar,
    coefficient: EnergyEquationCoefficient, in context: ModelContext,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws {
    guard date.timeIntervalSinceReferenceDate.isFinite, targets.isValid else {
      throw EnergyTargetError.invalidMeasurement
    }
    try EnergyTargetCalculator.validateManualTarget(
      calories: targets.calories, coefficient: coefficient)
    let keys = [
      TrainingDayPlan.templateKey(for: kind), TrainingDayPlan.dayKey(for: date, calendar: calendar),
    ]
    // Fetch both records before touching either one.
    let existing = try context.fetch(
      FetchDescriptor<TrainingDayPlan>(predicate: #Predicate { keys.contains($0.key) }))
    let original = existing.map { ($0, $0.kindRawValue, $0.targets) }
    var inserted: [TrainingDayPlan] = []
    for key in keys {
      if let plan = existing.first(where: { $0.key == key }) {
        plan.targets = targets
        plan.kindRawValue = kind.rawValue
      } else {
        let plan = TrainingDayPlan(key: key, kind: kind, targets: targets)
        context.insert(plan)
        inserted.append(plan)
      }
    }
    do {
      try persist(context)
    } catch {
      for (plan, previousKind, previousTargets) in original {
        plan.kindRawValue = previousKind
        plan.targets = previousTargets
      }
      for plan in inserted { context.delete(plan) }
      throw error
    }
  }
}
