import Foundation
import Testing

@testable import Caliber__DEV_

@MainActor
@Suite("Nutrition week summary")
struct NutritionWeekSummaryTests {
  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
  }

  private func date(_ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
  }

  private func entry(_ day: Int, calories: Double, quantity: Double = 1) -> DiaryEntry {
    let food = FoodItem(
      name: "Weekly fixture", calories: calories, proteinGrams: 10,
      carbGrams: 20, fatGrams: 5, servingDescription: "1 serving")
    return DiaryEntry(date: date(day), mealType: .lunch, foodItem: food, quantity: quantity)
  }

  @Test func missingDaysAreNotZeroAndServingsAreIncluded() {
    let summary = NutritionWeekSummary(
      entries: [entry(17, calories: 100, quantity: 2), entry(18, calories: 0)],
      now: date(18), calendar: calendar)
    #expect(summary.days.count == 7)
    #expect(summary.days.first?.date == date(12, hour: 0))
    #expect(summary.loggedDayCount == 2)
    #expect(summary.average(\.calories) == 100)
    #expect(summary.average(\.protein) == 15)
    #expect(summary.days.first?.hasEntries == false)
    #expect(summary.days.last?.hasEntries == true)
  }

  @Test func excludesOutsideWindowAndFutureLogs() {
    let summary = NutritionWeekSummary(
      entries: [entry(11, calories: 500), entry(19, calories: 800), entry(18, calories: 100)],
      now: date(18, hour: 10), calendar: calendar)
    #expect(summary.loggedDayCount == 0)
    #expect(summary.average(\.calories) == nil)
  }

  @Test func usesCalendarDaysAcrossDaylightSavingAndMidnight() {
    let now = date(4)
    let summary = NutritionWeekSummary(entries: [], now: now, calendar: calendar)
    #expect(summary.days.count == 7)
    #expect(
      summary.days.map { calendar.component(.hour, from: $0.date) } == Array(repeating: 0, count: 7)
    )
    let before = NutritionWeekSummary(
      entries: [entry(17, calories: 100)], now: date(18), calendar: calendar)
    let after = NutritionWeekSummary(entries: [], now: date(19), calendar: calendar)
    #expect(before.days.last?.date == date(18, hour: 0))
    #expect(after.days.last?.date == date(19, hour: 0))
    #expect(after.average(\.calories) == nil)
  }
}
