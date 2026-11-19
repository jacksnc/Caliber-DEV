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
  public let loggingDays: Int?
  public let macroGoalDays: Int?
  public let hidesStreaks: Bool

  private let calendar: Calendar
  private let totals: [Date: Totals]
  private let goals: MacroGrams?
  private let incompleteDays: Set<Date>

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
    coefficient: EnergyEquationCoefficient? = nil,
    now: Date, calendar: Calendar
  ) {
    let today = calendar.startOfDay(for: now)
    let targets = goals.flatMap { goals in
      MacroNutrient.allCases.allSatisfy { goals[$0].isFinite && goals[$0] > 0 } ? goals : nil
    }
    var days: [Date: Totals] = [:]
    var incomplete: Set<Date> = []
    for log in logs where log.date.timeIntervalSinceReferenceDate.isFinite {
      let date = calendar.startOfDay(for: log.date)
      guard date <= today else { continue }
      guard log.calories.isFinite, log.calories >= 0,
        MacroNutrient.allCases.allSatisfy({ log.macros[$0].isFinite && log.macros[$0] >= 0 })
      else {
        incomplete.insert(date)
        continue
      }
      days[date, default: Totals()].add(log)
    }

    let yesterday = Self.previousDay(before: today, calendar: calendar)
    let floor = (coefficient ?? .minusOneHundredSixtyOne).calorieFloor
    let recentDays = [yesterday, Self.previousDay(before: yesterday, calendar: calendar)]
    // Pause the optional feature after two low completed logs. A partial today or
    // a day without logs cannot tell us how much someone ate.
    let lowLoggedIntake = recentDays.allSatisfy {
      guard !incomplete.contains($0), let total = days[$0]?.calories else { return false }
      return total < floor
    }
    self.hidesStreaks =
      lowLoggedIntake || (calorieGoal.map { $0 > 0 && $0 < floor } ?? false)
    self.today = today
    self.calendar = calendar
    self.totals = days
    self.goals = targets
    self.incompleteDays = incomplete
    guard !hidesStreaks else {
      self.loggingDays = nil
      self.macroGoalDays = nil
      return
    }
    self.loggingDays = Self.run(
      starting: days[today] == nil ? yesterday : today, calendar: calendar
    ) { days[$0] != nil }
    // Completed days only. Today's daily indicator can still show progress.
    self.macroGoalDays = targets.map { goals in
      Self.run(starting: yesterday, calendar: calendar) { date in
        guard !incomplete.contains(date), let total = days[date] else { return false }
        return Self.isWithinGoals(total.macros, goals: goals)
      }
    }
  }

  public func status(on date: Date, includesGoalStatus: Bool = true) -> DayStatus {
    let date = calendar.startOfDay(for: date)
    guard date <= today else { return .future }
    guard let total = totals[date] else { return .noLog }
    if includesGoalStatus, !hidesStreaks, !incompleteDays.contains(date),
      let goals, Self.isWithinGoals(total.macros, goals: goals)
    {
      return .withinGoals
    }
    return .logged
  }

  private static func isWithinGoals(_ macros: MacroGrams, goals: MacroGrams) -> Bool {
    MacroNutrient.allCases.allSatisfy { macro in
      // One floating-point step at each bound keeps mathematically equal
      // portion sums in range despite binary rounding.
      let lower = (goals[macro] * 0.9).nextDown
      let upper = (goals[macro] * 1.1).nextUp
      return macros[macro].isFinite && macros[macro] >= lower && macros[macro] <= upper
    }
  }

  private static func previousDay(before start: Date, calendar: Calendar) -> Date {
    // Step across the boundary before finding midnight again. A DST change can
    // make a day's first clock time 01:00 instead of 00:00.
    calendar.startOfDay(for: start.addingTimeInterval(-1))
  }

  private static func run(
    starting start: Date, calendar: Calendar, matches: (Date) -> Bool
  ) -> Int {
    var date = start
    var count = 0
    while matches(date) {
      count += 1
      date = previousDay(before: date, calendar: calendar)
    }
    return count
  }
}
