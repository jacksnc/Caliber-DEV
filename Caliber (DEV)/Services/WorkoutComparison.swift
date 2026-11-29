import CaliberCore
import Foundation
import SwiftData

/// One completed working set, read from the stored kilograms and repetitions.
struct WorkoutComparisonSet: Equatable, Identifiable {
  let id: UUID
  let weightKilograms: Double
  let repetitions: Int
}

/// One finished workout's working sets for a single exercise.
struct WorkoutComparisonSession: Equatable, Identifiable {
  let workoutID: UUID
  let workoutName: String
  let startedAt: Date
  let completedAt: Date
  let sets: [WorkoutComparisonSet]
  var id: UUID { workoutID }
}

/// What the diary holds for one local date. "Logged" does not mean the day was
/// complete: the diary never records that, so callers label it "Daily food logged".
enum WorkoutComparisonFood: Equatable {
  case noFoodLogged
  /// `entriesWithoutFood` counts rows whose food was deleted; they add nothing
  /// to the totals, so the totals are partial when it is above zero.
  case logged(entryCount: Int, entriesWithoutFood: Int, totals: MacroTotals)
}

/// Compares the same lift across finished workouts. Read-only: nothing is saved.
///
/// Eligibility follows `TrainingWorkoutHistory.previousSets`: same stable exercise ID,
/// same gym (nil is its own scope), finished no later than the current workout started,
/// and the legacy rule that a set without a metric snapshot was entered as weight × reps.
@MainActor
enum WorkoutComparison {
  /// Completed working sets with a valid weight and at least one repetition.
  /// Warm-ups and every other set kind are left out.
  static func workingSets(in row: TrainingWorkoutExercise) -> [WorkoutComparisonSet] {
    row.sortedSets.compactMap { set in
      guard set.completedAt != nil, set.kind == .working else { return nil }
      let metric =
        WorkoutMetric(rawValue: set.metricTypeSnapshotRawValue ?? "") ?? .weightAndReps
      guard metric == .weightAndReps, set.repetitions > 0,
        set.weightKilograms.isFinite, set.weightKilograms >= 0
      else { return nil }
      return WorkoutComparisonSet(
        id: set.id, weightKilograms: set.weightKilograms, repetitions: set.repetitions)
    }
  }

  /// A row can open a comparison when its workout is finished, its exercise still
  /// exists, it is a weight-and-reps row, and it has at least one working set.
  static func isEligible(_ row: TrainingWorkoutExercise) -> Bool {
    guard let workout = row.workout, workout.completedAt != nil, row.exercise != nil,
      row.metric == .weightAndReps
    else { return false }
    return !workingSets(in: row).isEmpty
  }

  /// The row's own workout as a comparison session.
  static func session(for row: TrainingWorkoutExercise) -> WorkoutComparisonSession? {
    guard isEligible(row), let workout = row.workout, let completedAt = workout.completedAt,
      let exerciseID = row.exercise?.id
    else { return nil }
    return session(workout, completedAt: completedAt, exerciseID: exerciseID)
  }

  /// Earlier eligible sessions, most recent first. The first is the default.
  static func earlierSessions(
    for row: TrainingWorkoutExercise, in context: ModelContext
  ) throws -> [WorkoutComparisonSession] {
    guard isEligible(row), let current = row.workout, let exerciseID = row.exercise?.id
    else { return [] }
    return try context.fetch(FetchDescriptor<TrainingWorkout>())
      .compactMap { workout -> (TrainingWorkout, Date)? in
        // Active, overlapping and later workouts are never "earlier".
        guard workout.id != current.id, workout.gymID == current.gymID,
          let completedAt = workout.completedAt, completedAt <= current.startedAt
        else { return nil }
        return (workout, completedAt)
      }
      .sorted {
        if $0.1 == $1.1 { return $0.0.id.uuidString > $1.0.id.uuidString }
        return $0.1 > $1.1
      }
      .compactMap { session($0.0, completedAt: $0.1, exerciseID: exerciseID) }
  }

  /// The local calendar day a workout belongs to: the day it started.
  static func day(of session: WorkoutComparisonSession, calendar: Calendar) -> Date {
    calendar.startOfDay(for: session.startedAt)
  }

  /// Diary rows saved on the local date containing `day`, in meal-slot order.
  /// The meal slot is not a meal time, so no ordering by time of day is implied.
  static func entries(
    on day: Date, calendar: Calendar, in context: ModelContext
  ) throws -> [DiaryEntry] {
    let start = calendar.startOfDay(for: day)
    guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
    let descriptor = FetchDescriptor<DiaryEntry>(
      predicate: #Predicate { $0.date >= start && $0.date < end })
    let order = Dictionary(
      uniqueKeysWithValues: MealType.allCases.enumerated().map { ($0.element, $0.offset) })
    return try context.fetch(descriptor).sorted {
      let lhs = order[$0.mealType] ?? 0
      let rhs = order[$1.mealType] ?? 0
      if lhs != rhs { return lhs < rhs }
      return $0.id.uuidString < $1.id.uuidString
    }
  }

  /// Saved totals via `MacroCalculator`, with no food kept distinct from zero.
  static func food(for entries: [DiaryEntry]) -> WorkoutComparisonFood {
    guard !entries.isEmpty else { return .noFoodLogged }
    return .logged(
      entryCount: entries.count,
      entriesWithoutFood: entries.filter { $0.foodItem == nil }.count,
      totals: MacroCalculator.totals(for: entries))
  }

  private static func session(
    _ workout: TrainingWorkout, completedAt: Date, exerciseID: UUID
  ) -> WorkoutComparisonSession? {
    let sets = workout.sortedExercises
      .filter { $0.exercise?.id == exerciseID }
      .flatMap { workingSets(in: $0) }
    guard !sets.isEmpty else { return nil }
    return WorkoutComparisonSession(
      workoutID: workout.id, workoutName: workout.name, startedAt: workout.startedAt,
      completedAt: completedAt, sets: sets)
  }
}
