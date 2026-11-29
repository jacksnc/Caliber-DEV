import Foundation

/// Seven local calendar days ending today. Missing logs never imply zero intake.
struct NutritionWeekSummary {
  struct Day: Identifiable {
    let date: Date
    let totals: MacroTotals
    let hasEntries: Bool
    let coverage: DiaryDayCoverage
    var id: Date { date }
  }

  let days: [Day]
  var loggedDayCount: Int { days.filter(\.hasEntries).count }
  var finishedDayCount: Int { days.filter { $0.coverage == .finished }.count }

  init(
    entries: [DiaryEntry], now: Date = .now, calendar: Calendar = .current,
    reviews: [String: String] = [:]
  ) {
    let today = calendar.startOfDay(for: now)
    days = (0..<7).reversed().compactMap { offset in
      guard let date = calendar.date(byAdding: .day, value: -offset, to: today),
        let end = calendar.date(byAdding: .day, value: 1, to: date)
      else { return nil }
      let logged = entries.filter { $0.date >= date && $0.date < end && $0.date <= now }
      let key = DiaryDayReview.key(for: date, calendar: calendar)
      let hasEntries = !logged.isEmpty
      return Day(
        date: date, totals: MacroCalculator.totals(for: logged), hasEntries: hasEntries,
        coverage: DiaryDayCoverage(
          hasEntries: hasEntries, review: reviews[key].flatMap(DiaryDayReview.init(rawValue:))))
    }
  }

  /// Average of recorded days only, including a partial today and explicitly logged zeros.
  func average(_ key: KeyPath<MacroTotals, Double>) -> Double? {
    guard loggedDayCount > 0 else { return nil }
    return days.reduce(0) { $0 + $1.totals[keyPath: key] } / Double(loggedDayCount)
  }
}
