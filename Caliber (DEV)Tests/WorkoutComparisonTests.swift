import CaliberCore
import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@MainActor
@Suite("Workout comparison")
struct WorkoutComparisonTests {
  private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
  }()

  // Each test gets a new suite instance, so a fresh in-memory store.
  private let container: ModelContainer
  private let context: ModelContext
  private let bench: TrainingExercise

  init() throws {
    let schema = Schema([
      TrainingExercise.self, TrainingWorkout.self, TrainingWorkoutExercise.self,
      TrainingWorkoutSet.self, FoodItem.self, DiaryEntry.self,
    ])
    container = try ModelContainer(
      for: schema,
      configurations: [
        ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
      ])
    context = ModelContext(container)
    context.autosaveEnabled = false
    bench = TrainingExercise(name: "Comparison Bench")
    context.insert(bench)
  }

  private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    calendar.date(
      from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
  }

  private struct SetSpec {
    var kilograms: Double = 80
    var reps: Int = 5
    var completed = true
    var kind: WorkoutSetKind? = nil
    var legacyWarmup = false
    /// nil leaves the legacy column empty, which reads as weight × reps.
    var metric: WorkoutMetric? = .weightAndReps
  }

  /// A workout with one row for `exercise`. `completedAt` nil keeps it active.
  @discardableResult
  private func workout(
    _ exercise: TrainingExercise, name: String = "Push", startedAt: Date, completedAt: Date?,
    gymID: UUID? = nil, sets: [SetSpec] = [SetSpec()], in context: ModelContext
  ) -> TrainingWorkoutExercise {
    let workout = TrainingWorkout(name: name, startedAt: startedAt)
    workout.completedAt = completedAt
    workout.gymID = gymID
    context.insert(workout)
    let row = TrainingWorkoutExercise(position: 0, exercise: exercise)
    context.insert(row)
    workout.exercises.append(row)
    for (index, spec) in sets.enumerated() {
      let set = TrainingWorkoutSet(position: index, isWarmup: spec.legacyWarmup)
      if let kind = spec.kind { set.kind = kind }
      set.weightKilograms = spec.kilograms
      set.enteredWeight = spec.kilograms
      set.enteredWeightUnitRawValue = "kg"
      set.repetitions = spec.reps
      set.metricTypeSnapshotRawValue = spec.metric?.rawValue
      set.completedAt = spec.completed ? startedAt.addingTimeInterval(60) : nil
      context.insert(set)
      row.sets.append(set)
    }
    return row
  }

  // MARK: Eligibility

  @Test func defaultsToMostRecentEarlierSessionAndListsOthers() throws {
    workout(bench, name: "Oldest", startedAt: date(10, 9), completedAt: date(10, 10), in: context)
    workout(bench, name: "Recent", startedAt: date(20, 9), completedAt: date(20, 10), in: context)
    let current = workout(
      bench, name: "Today", startedAt: date(27, 9), completedAt: date(27, 10), in: context)

    let earlier = try WorkoutComparison.earlierSessions(for: current, in: context)
    #expect(earlier.map(\.workoutName) == ["Recent", "Oldest"])
    #expect(WorkoutComparison.session(for: current)?.workoutName == "Today")
  }

  @Test func excludesActiveOverlappingFutureAndOtherGymWorkouts() throws {
    let gym = UUID()
    workout(
      bench, name: "Eligible", startedAt: date(20, 9), completedAt: date(20, 10), gymID: gym,
      in: context)
    workout(
      bench, name: "Active", startedAt: date(21, 9), completedAt: nil, gymID: gym,
      in: context)
    workout(
      bench, name: "Other gym", startedAt: date(22, 9), completedAt: date(22, 10),
      gymID: UUID(), in: context)
    workout(
      bench, name: "No gym", startedAt: date(23, 9), completedAt: date(23, 10),
      in: context)
    // Finished after the current workout had started.
    workout(
      bench, name: "Overlapping", startedAt: date(27, 8), completedAt: date(27, 9, 30),
      gymID: gym, in: context)
    workout(
      bench, name: "Future", startedAt: date(28, 9), completedAt: date(28, 10), gymID: gym,
      in: context)
    let current = workout(
      bench, startedAt: date(27, 9), completedAt: date(27, 10), gymID: gym, in: context)

    let earlier = try WorkoutComparison.earlierSessions(for: current, in: context)
    #expect(earlier.map(\.workoutName) == ["Eligible"])
  }

  @Test func nilGymIsItsOwnScope() throws {
    workout(
      bench, name: "Gym", startedAt: date(20, 9), completedAt: date(20, 10), gymID: UUID(),
      in: context)
    workout(
      bench, name: "No gym", startedAt: date(21, 9), completedAt: date(21, 10),
      in: context)
    let current = workout(bench, startedAt: date(27, 9), completedAt: date(27, 10), in: context)

    let earlier = try WorkoutComparison.earlierSessions(for: current, in: context)
    #expect(earlier.map(\.workoutName) == ["No gym"])
  }

  @Test func onlyCompletedValidWorkingWeightAndRepsSetsCount() throws {
    let row = workout(
      bench, startedAt: date(20, 9), completedAt: date(20, 10),
      sets: [
        SetSpec(kilograms: 40, legacyWarmup: true),
        SetSpec(kilograms: 60, kind: .warmup),
        SetSpec(kilograms: 100, kind: .topSet),
        SetSpec(kilograms: 80, reps: 0),
        SetSpec(kilograms: 80, completed: false),
        SetSpec(kilograms: -5),
        SetSpec(kilograms: 80, metric: .duration),
        SetSpec(kilograms: 82.5, reps: 6),
        // A legacy set without a snapshot was entered as weight × reps.
        SetSpec(kilograms: 85, reps: 4, metric: nil),
      ], in: context)

    let sets = WorkoutComparison.workingSets(in: row)
    #expect(sets.map(\.weightKilograms) == [82.5, 85])
    #expect(sets.map(\.repetitions) == [6, 4])
  }

  @Test func earlierWorkoutWithOnlyIneligibleSetsIsSkipped() throws {
    workout(
      bench, name: "Warm-ups only", startedAt: date(25, 9), completedAt: date(25, 10),
      sets: [SetSpec(legacyWarmup: true)], in: context)
    workout(bench, name: "Real", startedAt: date(20, 9), completedAt: date(20, 10), in: context)
    let current = workout(bench, startedAt: date(27, 9), completedAt: date(27, 10), in: context)

    let earlier = try WorkoutComparison.earlierSessions(for: current, in: context)
    #expect(earlier.map(\.workoutName) == ["Real"])
  }

  @Test func otherExercisesAreNotCompared() throws {
    let squat = TrainingExercise(name: "Comparison Squat")
    context.insert(squat)
    workout(squat, startedAt: date(20, 9), completedAt: date(20, 10), in: context)
    let current = workout(bench, startedAt: date(27, 9), completedAt: date(27, 10), in: context)

    #expect(try WorkoutComparison.earlierSessions(for: current, in: context).isEmpty)
  }

  @Test func activeIncompatibleAndDeletedRowsAreNotEligible() throws {
    let active = workout(bench, startedAt: date(27, 9), completedAt: nil, in: context)
    #expect(!WorkoutComparison.isEligible(active))

    let plank = TrainingExercise(name: "Comparison Plank", metricType: .duration)
    context.insert(plank)
    let timed = workout(plank, startedAt: date(26, 9), completedAt: date(26, 10), in: context)
    #expect(!WorkoutComparison.isEligible(timed))

    let warmups = workout(
      bench, startedAt: date(25, 9), completedAt: date(25, 10),
      sets: [SetSpec(legacyWarmup: true)], in: context)
    #expect(!WorkoutComparison.isEligible(warmups))

    let orphan = workout(bench, startedAt: date(24, 9), completedAt: date(24, 10), in: context)
    orphan.exercise = nil
    #expect(!WorkoutComparison.isEligible(orphan))
    #expect(try WorkoutComparison.earlierSessions(for: orphan, in: context).isEmpty)
  }

  // MARK: Dates and food

  private func food(
    _ name: String, calories: Double, protein: Double = 0, carbs: Double = 0, fat: Double = 0,
    in context: ModelContext
  ) -> FoodItem {
    let item = FoodItem(
      name: name, calories: calories, proteinGrams: protein, carbGrams: carbs, fatGrams: fat,
      servingDescription: "1 serving")
    context.insert(item)
    return item
  }

  @Test func entriesUseTheLocalDateOfTheWorkoutStart() throws {
    let rice = food("Rice", calories: 200, protein: 4, carbs: 44, fat: 1, in: context)
    let logs: [(Date, MealType)] = [
      (date(19, 23, 59), .snack),  // previous local day
      (date(20, 0, 0), .breakfast),
      (date(20, 23, 59), .dinner),
      (date(21, 0, 0), .breakfast),  // next local day
    ]
    for (when, meal) in logs {
      context.insert(DiaryEntry(date: when, mealType: meal, foodItem: rice, quantity: 1.5))
    }
    // Started late and finished after midnight: it belongs to the day it started.
    let row = workout(bench, startedAt: date(20, 23, 0), completedAt: date(21, 0, 30), in: context)
    let session = try #require(WorkoutComparison.session(for: row))
    let day = WorkoutComparison.day(of: session, calendar: calendar)
    #expect(day == date(20, 0))

    let entries = try WorkoutComparison.entries(on: day, calendar: calendar, in: context)
    #expect(entries.map(\.mealType) == [.breakfast, .dinner])
    #expect(
      WorkoutComparison.food(for: entries)
        == .logged(
          entryCount: 2, entriesWithoutFood: 0,
          totals: MacroTotals(calories: 600, protein: 12, carbs: 132, fat: 3)))
  }

  @Test func noFoodLoggedIsDistinctFromZeroAndPartialDays() throws {
    #expect(
      WorkoutComparison.food(
        for: try WorkoutComparison.entries(on: date(20, 12), calendar: calendar, in: context))
        == .noFoodLogged)

    let water = food("Water", calories: 0, in: context)
    context.insert(DiaryEntry(date: date(21, 8), mealType: .breakfast, foodItem: water))
    #expect(
      WorkoutComparison.food(
        for: try WorkoutComparison.entries(on: date(21, 12), calendar: calendar, in: context))
        == .logged(entryCount: 1, entriesWithoutFood: 0, totals: MacroTotals()))

    let eggs = food("Eggs", calories: 140, protein: 12, fat: 10, in: context)
    context.insert(DiaryEntry(date: date(22, 8), mealType: .breakfast, foodItem: eggs))
    let orphan = DiaryEntry(date: date(22, 13), mealType: .lunch, foodItem: eggs)
    context.insert(orphan)
    orphan.foodItem = nil
    #expect(
      WorkoutComparison.food(
        for: try WorkoutComparison.entries(on: date(22, 12), calendar: calendar, in: context))
        == .logged(
          entryCount: 2, entriesWithoutFood: 1,
          totals: MacroTotals(calories: 140, protein: 12, carbs: 0, fat: 10)))
  }
}
