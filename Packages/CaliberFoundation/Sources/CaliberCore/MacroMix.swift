import Foundation

public enum MacroNutrient: String, CaseIterable, Sendable {
  case protein, carbs, fat

  fileprivate var energyPerGram: Double { self == .fat ? 9 : 4 }
}

/// Grams of the three macros. Label calories and activity adjustments are separate inputs.
public struct MacroGrams: Equatable, Sendable {
  public let protein: Double
  public let carbs: Double
  public let fat: Double

  public init(protein: Double, carbs: Double, fat: Double) {
    self.protein = protein
    self.carbs = carbs
    self.fat = fat
  }

  public subscript(_ nutrient: MacroNutrient) -> Double {
    switch nutrient {
    case .protein: protein
    case .carbs: carbs
    case .fat: fat
    }
  }

  fileprivate var energy: Double { 4 * protein + 4 * carbs + 9 * fat }
}

public struct MacroMix: Equatable, Sendable {
  public struct Projection: Equatable, Sendable {
    public let grams: MacroGrams
    public let below: [MacroNutrient]
    public let above: [MacroNutrient]
  }

  public enum Status: Equatable, Sendable {
    case loggedTotals
    case earlyLogs
    case aboveRangeNow([MacroNutrient])
    case projected(Projection)
  }

  public let score: Int
  public let status: Status
  /// An early score can also carry an actual above-range status.
  public let isEarly: Bool

  public init?(logged: MacroGrams, goals: MacroGrams, isToday: Bool) {
    let nutrients = MacroNutrient.allCases
    guard nutrients.allSatisfy({ logged[$0].isFinite && logged[$0] >= 0 }),
      nutrients.allSatisfy({ goals[$0].isFinite && goals[$0] > 0 }),
      logged.energy.isFinite, logged.energy > 0, goals.energy.isFinite
    else { return nil }

    let loggedEnergy = logged.energy
    let goalEnergy = goals.energy
    func share(_ grams: MacroGrams, _ energy: Double, _ nutrient: MacroNutrient) -> Double {
      grams[nutrient] * nutrient.energyPerGram / energy
    }
    let difference = nutrients.reduce(0.0) { sum, nutrient in
      sum + abs(share(logged, loggedEnergy, nutrient) - share(goals, goalEnergy, nutrient))
    }
    score = Int((100 * max(0, min(1, 1 - difference / 2))).rounded())
    isEarly = isToday && loggedEnergy < goalEnergy / 4

    let alreadyAbove = nutrients.filter { logged[$0] > goals[$0] * 1.1 }
    if !isToday {
      status = .loggedTotals
    } else if !alreadyAbove.isEmpty {
      status = .aboveRangeNow(alreadyAbove)
    } else if loggedEnergy >= goalEnergy {
      status = .loggedTotals
    } else if isEarly {
      status = .earlyLogs
    } else {
      let scale = goalEnergy / loggedEnergy
      let grams = MacroGrams(
        protein: logged.protein * scale, carbs: logged.carbs * scale, fat: logged.fat * scale)
      status = .projected(
        Projection(
          grams: grams,
          below: nutrients.filter { grams[$0] < goals[$0] * 0.9 },
          above: nutrients.filter { grams[$0] > goals[$0] * 1.1 }))
    }
  }
}
