import Foundation
import Testing

@testable import CaliberCore

@Suite("Today nutrition streaks")
struct NutritionStreaksTests {
  private let goals = MacroGrams(protein: 100, carbs: 200, fat: 80)

  // The local date changes during the UTC evening before this DST transition.
  private var calendar: Calendar {
    var value = Calendar(identifier: .gregorian)
    value.timeZone = TimeZone(identifier: "America/New_York")!
    return value
  }

  private func date(_ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour))!
  }

  private func log(
    _ day: Int, _ protein: Double = 100, _ carbs: Double = 200, _ fat: Double = 80,
    calories: Double = 1_900
  ) -> NutritionStreaks.FoodLog {
    .init(
      date: date(day), calories: calories, macros: .init(protein: protein, carbs: carbs, fat: fat))
  }

  @Test func independentStreaksUseInclusiveBoundsAndCombineSameDayEntries() {
    let result = NutritionStreaks(
      logs: [log(5), log(6, 110, 180, 88), log(7, 40, 100, 40), log(7, 50, 100, 32)],
      goals: goals, calorieGoal: 2_000, now: date(8), calendar: calendar)
    #expect(result.loggingDays == 3)
    #expect(result.macroGoalDays == 3)
    #expect(result.status(on: date(7)) == .withinGoals)

    let edited = NutritionStreaks(
      logs: [log(5), log(6, 110, 180, 88), log(7, 110.01, 200, 80), log(8)],
      goals: goals, calorieGoal: 2_000, now: date(8), calendar: calendar)
    #expect(edited.loggingDays == 4)
    #expect(edited.macroGoalDays == 0)
    #expect(edited.status(on: date(8)) == .withinGoals)
    #expect(edited.status(on: date(7)) == .logged)
  }

  @Test func midnightCompletesTodayAndMissingDaysBreakRuns() {
    let logs = [log(6), log(8), log(9), log(10)]
    let result = NutritionStreaks(
      logs: logs, goals: goals, calorieGoal: 2_000, now: date(9, hour: 0), calendar: calendar)
    #expect(result.loggingDays == 2)
    #expect(result.macroGoalDays == 1)
    #expect(result.status(on: date(7)) == .noLog)
    #expect(result.status(on: date(10)) == .future)
    let withoutToday = NutritionStreaks(
      logs: [log(6), log(8)], goals: goals, calorieGoal: 2_000, now: date(9, hour: 0),
      calendar: calendar)
    #expect(withoutToday.loggingDays == 1)
    #expect(withoutToday.macroGoalDays == 1)
  }

  @Test func missingGoalsAndInvalidLogsDoNotEarnMacroDays() {
    let result = NutritionStreaks(
      logs: [log(7, .nan), log(8, 0, 0, 0, calories: 0)],
      goals: MacroGrams(protein: 100, carbs: 0, fat: 80), calorieGoal: nil,
      now: date(8), calendar: calendar)
    #expect(result.loggingDays == 1)
    #expect(result.macroGoalDays == nil)
    #expect(result.status(on: date(7)) == .noLog)
    #expect(result.status(on: date(8)) == .logged)
  }

  @Test func repeatedLowCompletedLogsPauseStreakPresentation() {
    let result = NutritionStreaks(
      logs: [log(6, calories: 700), log(7, calories: 600), log(8)],
      goals: goals, calorieGoal: 2_000, now: date(8), calendar: calendar)
    #expect(result.hidesStreaks)
    #expect(result.status(on: date(8)) == .logged)
    let partial = NutritionStreaks(
      logs: [log(7, calories: 600), log(8, calories: 50)],
      goals: goals, calorieGoal: 2_000, now: date(8), calendar: calendar)
    #expect(!partial.hidesStreaks)
  }
}
