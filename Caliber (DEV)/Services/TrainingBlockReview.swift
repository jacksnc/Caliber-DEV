import CaliberCore
import Foundation
import SwiftData

/// How far back a block review reaches from the selected workout's date.
enum TrainingBlockLength: Int, CaseIterable, Identifiable {
  case fourWeeks = 4
  case eightWeeks = 8

  var id: Int { rawValue }
  /// Local calendar days in the block, the selected workout's date included.
  var days: Int { rawValue * 7 }
  var title: String { "\(rawValue) weeks" }
}

/// Local calendar dates `[start, end)`. `lastDay` is the start of the selected
/// workout's date, which is the final day of the block.
struct TrainingBlockWindow: Equatable {
  let start: Date
  let lastDay: Date
  let end: Date

  func contains(_ date: Date) -> Bool { date >= start && date < end }
}

/// One saved diary row, by name only. `name` is nil when the food was deleted.
struct TrainingBlockFoodRow: Equatable, Identifiable {
  let id: UUID
  let meal: MealType
  let name: String?
  var isMissingFood: Bool { name == nil }
}

/// The diary for one local date shared by every session that started on it.
struct TrainingBlockDiaryDay: Equatable {
  let day: Date
  let coverage: DiaryDayCoverage
  /// In meal-slot order, as `WorkoutComparison.entries` returns them.
  let rows: [TrainingBlockFoodRow]
  var missingFoodCount: Int { rows.filter(\.isMissingFood).count }
}

/// One finished session of the lift inside the block.
struct TrainingBlockSession: Equatable, Identifiable {
  let session: WorkoutComparisonSession
  /// The local date the workout started, as `WorkoutComparison.day(of:)`.
  let day: Date
  /// Finished workouts of any lift or gym that started on `day`. They all share
  /// one diary date, so the screen says so when this is above one.
  let workoutsOnDay: Int
  /// True for the workout the review was opened from.
  let isSelected: Bool
  var id: UUID { session.id }
}

/// Lists one lift's finished sessions over a dated block. Read-only: nothing is saved.
///
/// Matching follows `WorkoutComparison`: same stable exercise ID, same gym (nil is its
/// own scope), finished workouts only, and completed working weight × reps sets by
/// `WorkoutComparison.workingSets`, including the legacy rule for unsnapshotted sets.
/// Unlike `earlierSessions`, every finished session whose start falls on a date in the
/// block is listed, including later ones on the selected workout's own date.
@MainActor
enum TrainingBlockReview {
  /// The `length.days` local dates ending on the date `lastDate` falls on. Built with
  /// calendar arithmetic, so daylight-saving changes never move a boundary.
  static func window(
    ending lastDate: Date, length: TrainingBlockLength, calendar: Calendar
  ) -> TrainingBlockWindow? {
    let lastDay = calendar.startOfDay(for: lastDate)
    guard let end = calendar.date(byAdding: .day, value: 1, to: lastDay),
      let start = calendar.date(byAdding: .day, value: 1 - length.days, to: lastDay)
    else { return nil }
    return TrainingBlockWindow(start: start, lastDay: lastDay, end: end)
  }

  /// The block ending on the selected workout's local start date, or nil when the row
  /// cannot be reviewed (see `WorkoutComparison.isEligible`).
  static func window(
    for row: TrainingWorkoutExercise, length: TrainingBlockLength, calendar: Calendar
  ) -> TrainingBlockWindow? {
    guard WorkoutComparison.isEligible(row), let workout = row.workout else { return nil }
    return window(ending: workout.startedAt, length: length, calendar: calendar)
  }

  /// Finished sessions of the row's lift at the row's gym, newest first by start.
  static func sessions(
    for row: TrainingWorkoutExercise, length: TrainingBlockLength, calendar: Calendar,
    in context: ModelContext
  ) throws -> [TrainingBlockSession] {
    guard let window = window(for: row, length: length, calendar: calendar),
      let selected = row.workout, let exerciseID = row.exercise?.id
    else { return [] }
    let start = window.start
    let end = window.end
    let descriptor = FetchDescriptor<TrainingWorkout>(
      predicate: #Predicate { $0.startedAt >= start && $0.startedAt < end })
    let finished = try context.fetch(descriptor).filter { $0.completedAt != nil }

    var workoutsPerDay: [Date: Int] = [:]
    for workout in finished {
      workoutsPerDay[calendar.startOfDay(for: workout.startedAt), default: 0] += 1
    }

    let sameGym = finished.filter { $0.gymID == selected.gymID }.sorted(by: isNewer)
    return sameGym.compactMap { workout -> TrainingBlockSession? in
      guard let completedAt = workout.completedAt,
        let session = WorkoutComparison.session(
          workout, completedAt: completedAt, exerciseID: exerciseID)
      else { return nil }
      let day = WorkoutComparison.day(of: session, calendar: calendar)
      return TrainingBlockSession(
        session: session, day: day, workoutsOnDay: workoutsPerDay[day] ?? 1,
        isSelected: workout.id == selected.id)
    }
  }

  /// The saved rows for `day`, read through `WorkoutComparison.entries`.
  static func diaryDay(
    on day: Date, mark: DiaryDayReview?, calendar: Calendar, in context: ModelContext
  ) throws -> TrainingBlockDiaryDay {
    let entries = try WorkoutComparison.entries(on: day, calendar: calendar, in: context)
    return TrainingBlockDiaryDay(
      day: calendar.startOfDay(for: day),
      coverage: DiaryDayCoverage(hasEntries: !entries.isEmpty, review: mark),
      rows: entries.map {
        TrainingBlockFoodRow(id: $0.id, meal: $0.mealType, name: $0.foodItem?.name)
      })
  }

  /// Distinct session dates, newest first, so each diary date is read once.
  static func days(of sessions: [TrainingBlockSession]) -> [Date] {
    var seen: Set<Date> = []
    return sessions.map(\.day).filter { seen.insert($0).inserted }
  }

  private static func isNewer(_ lhs: TrainingWorkout, _ rhs: TrainingWorkout) -> Bool {
    if lhs.startedAt != rhs.startedAt { return lhs.startedAt > rhs.startedAt }
    let lhsEnd = lhs.completedAt ?? .distantPast
    let rhsEnd = rhs.completedAt ?? .distantPast
    if lhsEnd != rhsEnd { return lhsEnd > rhsEnd }
    return lhs.id.uuidString > rhs.id.uuidString
  }
}
