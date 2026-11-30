import Foundation
import Testing

@testable import CaliberCore

private let goals = MacroGrams(protein: 120, carbs: 180, fat: 60)

@Test func matchingSharesCanScorePerfectlyBeforeGoalsAreReached() throws {
  let logged = MacroGrams(protein: 40, carbs: 60, fat: 20)
  let result = try #require(MacroMix(logged: logged, goals: goals, isToday: true))
  #expect(result.score == 100)
  #expect(!result.isEarly)
  guard case .projected(let projection) = result.status else {
    Issue.record("Expected projected totals.")
    return
  }
  #expect(projection.grams == goals)
  #expect(projection.below.isEmpty)
  #expect(projection.above.isEmpty)
}

@Test func highMixScoreCanStillProjectCarbsAboveRange() throws {
  let goals = MacroGrams(protein: 150, carbs: 200, fat: 60)
  let logged = MacroGrams(protein: 50, carbs: 80, fat: 20)
  let result = try #require(MacroMix(logged: logged, goals: goals, isToday: true))
  #expect(result.score == 96)
  guard case .projected(let projection) = result.status else {
    Issue.record("Expected projected totals.")
    return
  }
  #expect(abs(projection.grams.carbs - 221.714285714) < 0.000001)
  #expect(projection.below.isEmpty)
  #expect(projection.above == [.carbs])
}

@Test func projectionBeginsAtOneQuarterAndStopsAtFullBudgetOrHistoricalDay() {
  let firstLog = MacroGrams(protein: 30, carbs: 45, fat: 14)
  let quarter = MacroGrams(protein: 30, carbs: 45, fat: 15)
  #expect(MacroMix(logged: firstLog, goals: goals, isToday: true)?.status == .earlyLogs)
  #expect(MacroMix(logged: quarter, goals: goals, isToday: true)?.isEarly == false)
  #expect(MacroMix(logged: goals, goals: goals, isToday: true)?.status == .loggedTotals)
  #expect(MacroMix(logged: quarter, goals: goals, isToday: false)?.status == .loggedTotals)
  #expect(MacroMix(logged: firstLog, goals: goals, isToday: false)?.isEarly == false)
}

@Test func rangeIncludesBoundaryAndActualOverageOverridesAnEarlyProjection() throws {
  let goals = MacroGrams(protein: 100, carbs: 100, fat: 100)
  let logged = MacroGrams(protein: 45, carbs: 55, fat: 50)
  let result = try #require(MacroMix(logged: logged, goals: goals, isToday: true))
  guard case .projected(let projection) = result.status else {
    Issue.record("Expected projected totals.")
    return
  }
  #expect(projection.grams == MacroGrams(protein: 90, carbs: 110, fat: 100))
  #expect(projection.above.isEmpty)
  #expect(projection.below.isEmpty)

  let exceeded = MacroGrams(protein: 111, carbs: 0, fat: 0)
  let largeGoals = MacroGrams(protein: 100, carbs: 200, fat: 100)
  let early = MacroMix(logged: exceeded, goals: largeGoals, isToday: true)
  #expect(early?.isEarly == true)
  #expect(early?.status == .aboveRangeNow([.protein]))
}

@Test func noUsableIntakeOrIncompleteGoalsDoesNotProduceAScore() {
  for invalid in [0.0, -.infinity, .infinity, .nan, -1, .greatestFiniteMagnitude] {
    let badGoals = MacroGrams(protein: 120, carbs: 180, fat: invalid)
    #expect(MacroMix(logged: goals, goals: badGoals, isToday: true) == nil)
  }
  let empty = MacroGrams(protein: 0, carbs: 0, fat: 0)
  #expect(MacroMix(logged: empty, goals: goals, isToday: true) == nil)
  let invalid = MacroGrams(protein: 20, carbs: .nan, fat: 5)
  #expect(MacroMix(logged: invalid, goals: goals, isToday: true) == nil)
}
