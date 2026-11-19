import Foundation

/// Calendar-day consistency derived from saved, portion-adjusted diary entries.
public struct NutritionStreaks {
  public struct FoodLog {
    public let date: Date
    public let calories: Double
    public let macros: MacroGrams

    public init(date: Date, calories: Double, macros: MacroGrams) {
      self.date = date
      self.calories = calories
      self.macros = macros
    }
  }

  public enum DayStatus: Equatable {
    case future, noLog, logged, withinGoals
  }

  public let today: Date
  public let loggingDays: Int
  public let macroGoalDays: Int?
  public let hidesStreaks: Bool

  private let calendar: Calendar
  private let totals: [Date: Totals]
  private let goals: MacroGrams?
  private static let goalFraction = 0.10

  private struct Totals {
    var calories = 0.0
    var protein = 0.0
    var carbs = 0.0
    var fat = 0.0

    var macros: MacroGrams { MacroGrams(protein: protein, carbs: carbs, fat: fat) }

    mutating func add(_ log: FoodLog) {
      calories += log.calories
      protein += log.macros.protein
      carbs += log.macros.carbs
      fat += log.macros.fat
    }
  }

  public init(
    logs: [FoodLog], goals: MacroGrams?, calorieGoal: Double?,
    now: Date, calendar: Calendar
  ) {
    let today = calendar.startOfDay(for: now)
    let targets = goals.flatMap { goals in
      MacroNutrient.allCases.allSatisfy { goals[$0].isFinite && goals[$0] > 0 } ? goals : nil
    }
    var days: [Date: Totals] = [:]
    for log in logs where log.date.timeIntervalSinceReferenceDate.isFinite {
      let date = calendar.startOfDay(for: log.date)
      guard date <= today, log.calories.isFinite, log.calories >= 0,
        MacroNutrient.allCases.allSatisfy({ log.macros[$0].isFinite && log.macros[$0] >= 0 })
      else { continue }
      days[date, default: Totals()].add(log)
    }

    let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
    let lowerFloor = EnergyEquationCoefficient.minusOneHundredSixtyOne.calorieFloor
    let recentDays = (1...2).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    // Pause the optional feature after two low completed logs. A partial today or
    // a day without logs cannot tell us how much someone ate.
    let lowLoggedIntake =
      recentDays.count == 2
      && recentDays.allSatisfy {
        guard let total = days[$0]?.calories else { return false }
        return total < lowerFloor
      }
    self.hidesStreaks =
      lowLoggedIntake || (calorieGoal.map { $0 > 0 && $0 < lowerFloor } ?? false)
    self.today = today
    self.calendar = calendar
    self.totals = days
    self.goals = targets
    self.loggingDays = Self.run(
      starting: days[today] == nil ? yesterday : today, calendar: calendar
    ) { days[$0] != nil }
    // Completed days only. Today's daily indicator can still show progress.
    self.macroGoalDays = targets.map { goals in
      Self.run(starting: yesterday, calendar: calendar) { date in
        days[date].map { Self.isWithinGoals($0.macros, goals: goals) } ?? false
      }
    }
  }

  public func status(on date: Date, includesGoalStatus: Bool = true) -> DayStatus {
    let date = calendar.startOfDay(for: date)
    guard date <= today else { return .future }
    guard let total = totals[date] else { return .noLog }
    if includesGoalStatus, !hidesStreaks, let goals, Self.isWithinGoals(total.macros, goals: goals)
    {
      return .withinGoals
    }
    return .logged
  }

  private static func isWithinGoals(_ macros: MacroGrams, goals: MacroGrams) -> Bool {
    MacroNutrient.allCases.allSatisfy { macro in
      let allowedDifference = goals[macro] * goalFraction
      return macros[macro] >= goals[macro] - allowedDifference
        && macros[macro] <= goals[macro] + allowedDifference
    }
  }

  private static func run(
    starting start: Date?, calendar: Calendar, matches: (Date) -> Bool
  ) -> Int {
    var date = start
    var count = 0
    while let day = date, matches(day) {
      count += 1
      date = calendar.date(byAdding: .day, value: -1, to: day)
    }
    return count
  }
}
