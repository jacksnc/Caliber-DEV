import Foundation

nonisolated enum DiaryDay {
  /// The seven local calendar days ending on the given date, oldest first.
  static func recentDates(ending date: Date, calendar: Calendar) -> [Date] {
    guard date.timeIntervalSinceReferenceDate.isFinite else { return [] }
    let today = calendar.startOfDay(for: date)
    return (0..<7).reversed().compactMap {
      calendar.date(byAdding: .day, value: -$0, to: today)
    }
  }

  /// A diary following today advances at midnight. Browsed dates and active
  /// editors retain their selected date.
  static func refreshSelection(
    _ selection: Date, previousNow: Date, now: Date, hasOpenEditor: Bool, calendar: Calendar
  ) -> Date {
    guard !hasOpenEditor, calendar.isDate(selection, inSameDayAs: previousNow),
      !calendar.isDate(previousNow, inSameDayAs: now)
    else { return selection }
    return now
  }

  static func previous(before date: Date, calendar: Calendar) -> Date? {
    guard date.timeIntervalSinceReferenceDate.isFinite else { return nil }
    return calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: date))
  }
  static func lastInstant(of date: Date, calendar: Calendar) -> Date? {
    guard date.timeIntervalSinceReferenceDate.isFinite,
      let day = calendar.dateInterval(of: .day, for: date)
    else { return nil }
    return Date(timeIntervalSinceReferenceDate: day.end.timeIntervalSinceReferenceDate.nextDown)
  }
}
