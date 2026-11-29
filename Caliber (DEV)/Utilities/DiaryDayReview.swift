import Foundation

/// An explicit review of one civil date. A logged day starts unreviewed.
enum DiaryDayReview: String {
  case finished
  case partial

  static func key(for date: Date, calendar: Calendar) -> String {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = calendar.timeZone
    let parts = gregorian.dateComponents([.era, .year, .month, .day], from: date)
    return "\(parts.era ?? 0)-\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
  }
}

enum DiaryDayCoverage: Hashable {
  case noEntries
  case unreviewed
  case partial
  case finished

  init(hasEntries: Bool, review: DiaryDayReview?) {
    guard hasEntries else {
      self = .noEntries
      return
    }
    switch review {
    case .finished: self = .finished
    case .partial: self = .partial
    case nil: self = .unreviewed
    }
  }
}
