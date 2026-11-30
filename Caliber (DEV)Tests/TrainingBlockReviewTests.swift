import CaliberCore
import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@MainActor
@Suite("Training block review")
struct TrainingBlockReviewTests {
  private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    // Daylight saving ends on 1 Nov 2026 here, inside both blocks.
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
    bench = TrainingExercise(name: "Block Bench")
    context.insert(bench)
  }

  private func date(_ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    calendar.date(
      from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
  }

  private struct SetSpec {
    var kilograms: Double = 80
    var reps: Int = 5
    var kind: WorkoutSetKind? = nil
    /// nil leaves the legacy column empty, which reads as weight × reps.
    var metric: WorkoutMetric? = .weightAndReps
  }

  private func addRow(
    _ exercise: TrainingExercise, to workout: TrainingWorkout, position: Int = 0,
    sets: [SetSpec] = [SetSpec()]
  ) -> TrainingWorkoutExercise {
    let row = TrainingWorkoutExercise(position: position, exercise: exercise)
    context.insert(row)
    workout.exercises.append(row)
    for (index, spec) in sets.enumerated() {
      let set = TrainingWorkoutSet(position: index)
      if let kind = spec.kind { set.kind = kind }
      set.weightKilograms = spec.kilograms
      set.enteredWeight = spec.kilograms
      set.enteredWeightUnitRawValue = "kg"
      set.repetitions = spec.reps
      set.metricTypeSnapshotRawValue = spec.metric?.rawValue
      set.completedAt = workout.startedAt.addingTimeInterval(60)
      context.insert(set)
      row.sets.append(set)
    }
    return row
  }

  /// A workout with one row for `exercise`. `finished` false keeps it active.
  @discardableResult
  private func workout(
    _ exercise: TrainingExercise, name: String = "Push", startedAt: Date, finished: Bool = true,
    gymID: UUID? = nil, sets: [SetSpec] = [SetSpec()]
  ) -> TrainingWorkoutExercise {
    let workout = TrainingWorkout(name: name, startedAt: startedAt)
    workout.completedAt = finished ? startedAt.addingTimeInterval(3600) : nil
    workout.gymID = gymID
    context.insert(workout)
    return addRow(exercise, to: workout, sets: sets)
  }

  private func names(_ row: TrainingWorkoutExercise, _ length: TrainingBlockLength = .fourWeeks)
    throws -> [String]
  {
    try TrainingBlockReview.sessions(for: row, length: length, calendar: calendar, in: context)
      .map(\.session.workoutName)
  }

  // MARK: Date windows

  @Test func fourAndEightWeekWindowsEndOnTheWorkoutDateInclusive() throws {
    let four = try #require(
      TrainingBlockReview.window(ending: date(11, 29, 18), length: .fourWeeks, calendar: calendar))
    #expect(four.start == date(11, 2))
    #expect(four.lastDay == date(11, 29))
    #expect(four.end == date(11, 30))
    #expect(calendar.dateComponents([.day], from: four.start, to: four.end).day == 28)

    // Starts before the daylight-saving change and still lands on local midnight.
    let eight = try #require(
      TrainingBlockReview.window(ending: date(11, 29, 6), length: .eightWeeks, calendar: calendar))
    #expect(eight.start == date(10, 5))
    #expect(eight.end == date(11, 30))
    #expect(calendar.dateComponents([.day], from: eight.start, to: eight.end).day == 56)
  }

  @Test func windowBoundariesAreLocalMidnights() throws {
    let window = try #require(
      TrainingBlockReview.window(ending: date(11, 29, 9), length: .fourWeeks, calendar: calendar))
    #expect(!window.contains(date(11, 1, 23, 59)))
    #expect(window.contains(date(11, 2, 0, 0)))
    #expect(window.contains(date(11, 29, 23, 59)))
    #expect(!window.contains(date(11, 30, 0, 0)))
  }

  @Test func windowIsNilForIneligibleRows() {
    let active = workout(bench, startedAt: date(11, 29, 9), finished: false)
    #expect(TrainingBlockReview.window(for: active, length: .fourWeeks, calendar: calendar) == nil)

    let warmups = workout(bench, startedAt: date(11, 28, 9), sets: [SetSpec(kind: .warmup)])
    #expect(TrainingBlockReview.window(for: warmups, length: .fourWeeks, calendar: calendar) == nil)
  }

  // MARK: Matching

  @Test func listsSessionsInsideTheBlockNewestFirst() throws {
    workout(bench, name: "Before block", startedAt: date(11, 1, 23, 59))
    workout(bench, name: "First day", startedAt: date(11, 2, 0, 0))
    workout(bench, name: "Middle", startedAt: date(11, 15, 9))
    workout(bench, name: "Later same day", startedAt: date(11, 29, 19))
    workout(bench, name: "Next day", startedAt: date(11, 30, 0, 0))
    let selected = workout(bench, name: "Selected", startedAt: date(11, 29, 9))

    #expect(try names(selected) == ["Later same day", "Selected", "Middle", "First day"])
    let sessions = try TrainingBlockReview.sessions(
      for: selected, length: .fourWeeks, calendar: calendar, in: context)
    #expect(sessions.filter(\.isSelected).map(\.session.workoutName) == ["Selected"])

    #expect(
      try names(selected, .eightWeeks) == [
        "Later same day", "Selected", "Middle", "First day", "Before block",
      ])
  }

  @Test func excludesActiveOtherGymOtherLiftAndIneligibleSessions() throws {
    let gym = UUID()
    let squat = TrainingExercise(name: "Block Squat")
    context.insert(squat)
    workout(bench, name: "Eligible", startedAt: date(11, 20, 9), gymID: gym)
    workout(bench, name: "Active", startedAt: date(11, 21, 9), finished: false, gymID: gym)
    workout(bench, name: "Other gym", startedAt: date(11, 22, 9), gymID: UUID())
    workout(bench, name: "No gym", startedAt: date(11, 23, 9))
    workout(squat, name: "Squat day", startedAt: date(11, 24, 9), gymID: gym)
    workout(
      bench, name: "Warm-ups only", startedAt: date(11, 25, 9), gymID: gym,
      sets: [SetSpec(kind: .warmup)])
    workout(
      bench, name: "Timed", startedAt: date(11, 26, 9), gymID: gym,
      sets: [SetSpec(metric: .duration)])
    let selected = workout(bench, name: "Selected", startedAt: date(11, 29, 9), gymID: gym)

    #expect(try names(selected) == ["Selected", "Eligible"])
  }

  @Test func nilGymIsItsOwnScope() throws {
    workout(bench, name: "Gym", startedAt: date(11, 20, 9), gymID: UUID())
    workout(bench, name: "No gym", startedAt: date(11, 21, 9))
    let selected = workout(bench, name: "Selected", startedAt: date(11, 29, 9))

    #expect(try names(selected) == ["Selected", "No gym"])
  }

  @Test func keepsOnlyCompletedWorkingSetsWithTheLegacyRule() throws {
    let selected = workout(
      bench, startedAt: date(11, 29, 9),
      sets: [
        SetSpec(kilograms: 60, kind: .warmup),
        SetSpec(kilograms: 100, kind: .topSet),
        SetSpec(kilograms: 80, reps: 0),
        SetSpec(kilograms: 82.5, reps: 6),
        // A legacy set without a snapshot was entered as weight × reps.
        SetSpec(kilograms: 85, reps: 4, metric: nil),
      ])
    let incomplete = try #require(selected.sortedSets.last)
    incomplete.completedAt = nil
    let sessions = try TrainingBlockReview.sessions(
      for: selected, length: .fourWeeks, calendar: calendar, in: context)

    #expect(sessions.count == 1)
    #expect(sessions.first?.session.sets.map(\.weightKilograms) == [82.5])
    #expect(sessions.first?.session.sets.map(\.repetitions) == [6])
  }

  @Test func repeatedRowsOfTheLiftInOneWorkoutAreJoinedInOrder() throws {
    let selected = workout(
      bench, name: "Selected", startedAt: date(11, 29, 9), sets: [SetSpec(kilograms: 80)])
    let parent = try #require(selected.workout)
    _ = addRow(bench, to: parent, position: 1, sets: [SetSpec(kilograms: 70, reps: 8)])

    let sessions = try TrainingBlockReview.sessions(
      for: selected, length: .fourWeeks, calendar: calendar, in: context)
    #expect(sessions.count == 1)
    #expect(sessions.first?.session.sets.map(\.weightKilograms) == [80, 70])
  }

  @Test func countsEveryFinishedWorkoutThatSharesADate() throws {
    let squat = TrainingExercise(name: "Block Squat")
    context.insert(squat)
    workout(squat, name: "Legs", startedAt: date(11, 29, 7))
    workout(squat, name: "Unfinished", startedAt: date(11, 29, 8), finished: false)
    workout(bench, name: "Evening", startedAt: date(11, 29, 19))
    workout(bench, name: "Alone", startedAt: date(11, 20, 9))
    let selected = workout(bench, name: "Selected", startedAt: date(11, 29, 9))

    let sessions = try TrainingBlockReview.sessions(
      for: selected, length: .fourWeeks, calendar: calendar, in: context)
    #expect(sessions.map(\.session.workoutName) == ["Evening", "Selected", "Alone"])
    #expect(sessions.map(\.workoutsOnDay) == [3, 3, 1])
    #expect(TrainingBlockReview.days(of: sessions) == [date(11, 29), date(11, 20)])
  }

  @Test func ineligibleRowsHaveNoSessions() throws {
    workout(bench, startedAt: date(11, 20, 9))
    let active = workout(bench, startedAt: date(11, 29, 9), finished: false)
    #expect(try names(active).isEmpty)

    let orphan = workout(bench, startedAt: date(11, 28, 9))
    orphan.exercise = nil
    #expect(try names(orphan).isEmpty)
  }

  @Test func lateWorkoutBelongsToTheDateItStarted() throws {
    let selected = workout(bench, name: "Late", startedAt: date(11, 29, 23, 30))
    let sessions = try TrainingBlockReview.sessions(
      for: selected, length: .fourWeeks, calendar: calendar, in: context)
    #expect(sessions.first?.day == date(11, 29))
    #expect(sessions.first?.session.completedAt ?? .distantPast > date(11, 30))
  }

  // MARK: Diary coverage

  @Test func emptyTakesPrecedenceAndUnmarkedLoggedDaysAreUnreviewed() {
    #expect(DiaryDayCoverage(hasEntries: false, review: .finished) == .noEntries)
    #expect(DiaryDayCoverage(hasEntries: true, review: nil) == .unreviewed)
    #expect(DiaryDayCoverage(hasEntries: true, review: .partial) == .partial)
    #expect(DiaryDayCoverage(hasEntries: true, review: .finished) == .finished)
  }

  @Test func diaryDayListsRowsByNameAndFlagsDeletedFood() throws {
    let rice = FoodItem(
      name: "Rice", calories: 200, proteinGrams: 4, carbGrams: 44, fatGrams: 1,
      servingDescription: "1 cup")
    context.insert(rice)
    context.insert(DiaryEntry(date: date(11, 28, 23, 59), mealType: .snack, foodItem: rice))
    context.insert(DiaryEntry(date: date(11, 29, 19), mealType: .dinner, foodItem: rice))
    context.insert(DiaryEntry(date: date(11, 29, 8), mealType: .breakfast, foodItem: rice))
    let orphan = DiaryEntry(date: date(11, 29, 12), mealType: .lunch, foodItem: rice)
    context.insert(orphan)
    orphan.foodItem = nil
    context.insert(DiaryEntry(date: date(11, 30, 0), mealType: .breakfast, foodItem: rice))

    let day = try TrainingBlockReview.diaryDay(
      on: date(11, 29, 15), mark: .partial, calendar: calendar, in: context)
    #expect(day.day == date(11, 29))
    #expect(day.coverage == .partial)
    #expect(day.rows.map(\.meal) == [.breakfast, .lunch, .dinner])
    #expect(day.rows.map(\.name) == ["Rice", nil, "Rice"])
    #expect(day.missingFoodCount == 1)

    let empty = try TrainingBlockReview.diaryDay(
      on: date(11, 27), mark: .finished, calendar: calendar, in: context)
    #expect(empty.coverage == .noEntries)
    #expect(empty.rows.isEmpty)
  }
}
