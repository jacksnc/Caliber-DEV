import Foundation
import Testing

@testable import Caliber__DEV_

@Test func recentDiaryDatesSpanSevenLocalDaysAcrossDaylightSaving() throws {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
  let date = try #require(
    calendar.date(from: DateComponents(year: 2026, month: 11, day: 4, hour: 13)))
  let days = DiaryDay.recentDates(ending: date, calendar: calendar)
  #expect(days.count == 7)
  #expect(days.map { calendar.component(.day, from: $0) } == [29, 30, 31, 1, 2, 3, 4])
  #expect(days.last == calendar.startOfDay(for: date))
  #expect(days[4].timeIntervalSince(days[3]) == 25 * 3600)
}

@Test func midnightAdvancesTodayAndPreservesBrowsedDatesAndOpenDrafts() throws {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
  let previousNow = try #require(
    calendar.date(from: DateComponents(year: 2026, month: 11, day: 14, hour: 23, minute: 55)))
  let now = previousNow.addingTimeInterval(600)
  let past = try #require(DiaryDay.previous(before: previousNow, calendar: calendar))
  #expect(
    DiaryDay.refreshSelection(
      previousNow, previousNow: previousNow, now: now, hasOpenEditor: false, calendar: calendar)
      == now)
  #expect(
    DiaryDay.refreshSelection(
      past, previousNow: previousNow, now: now, hasOpenEditor: false, calendar: calendar)
      == past)
  #expect(
    DiaryDay.refreshSelection(
      previousNow, previousNow: previousNow, now: now, hasOpenEditor: true, calendar: calendar)
      == previousNow)
}

@Test(arguments: [(3, 9, 23.0), (11, 2, 25.0)])
func previousDiaryDayFollowsLocalCalendarAcrossDST(month: Int, day: Int, hours: Double) throws {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = TimeZone(identifier: "America/New_York")!
  let selected = calendar.date(from: DateComponents(year: 2026, month: month, day: day))!
  let previous = try #require(DiaryDay.previous(before: selected, calendar: calendar))
  #expect(selected.timeIntervalSince(previous) == hours * 3600)
  #expect(calendar.component(.day, from: previous) == day - 1)
  let last = try #require(DiaryDay.lastInstant(of: previous, calendar: calendar))
  #expect(calendar.isDate(last, inSameDayAs: previous))
  #expect(last < selected)
  #expect(!calendar.isDate(selected, inSameDayAs: previous))
}
