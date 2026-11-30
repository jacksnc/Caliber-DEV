import CaliberCore
import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@MainActor
@Suite(.serialized)
struct TrainingDayPlanTests {
  private let lifting = MacroTotals(calories: 2400, protein: 151.5, carbs: 250, fat: 72)
  private let rest = MacroTotals(calories: 2100, protein: 145, carbs: 190, fat: 72)

  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
  }

  @Test func templatesAreReusableAndEarlierDaysKeepTheirSnapshot() throws {
    let database = try ModelContainer(
      for: TrainingDayPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let context = database.mainContext
    let first = calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 10))!
    let second = calendar.date(byAdding: .day, value: 1, to: first)!
    let updatedLifting = MacroTotals(calories: 2600, protein: 160, carbs: 280, fat: 72)
    try TrainingDayPlanEditor.save(
      kind: .lifting, targets: lifting, date: first, calendar: calendar, coefficient: .plusFive,
      in: context)
    try TrainingDayPlanEditor.save(
      kind: .rest, targets: rest, date: second, calendar: calendar, coefficient: .plusFive,
      in: context)
    try TrainingDayPlanEditor.save(
      kind: .lifting, targets: updatedLifting, date: second, calendar: calendar,
      coefficient: .plusFive, in: context)
    let reopened = try ModelContext(database).fetch(FetchDescriptor<TrainingDayPlan>())
    let records = Dictionary(uniqueKeysWithValues: reopened.map { ($0.key, $0) })
    #expect(records.count == 4)
    #expect(records[TrainingDayPlan.dayKey(for: first, calendar: calendar)]?.targets == lifting)
    #expect(
      records[TrainingDayPlan.dayKey(for: second, calendar: calendar)]?.targets == updatedLifting)
    #expect(records[TrainingDayPlan.templateKey(for: .lifting)]?.targets == updatedLifting)
    #expect(records[TrainingDayPlan.templateKey(for: .rest)]?.targets == rest)
  }

  @Test func addingBothModelsPreservesExistingStoreData() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent("LifterMigration.store")
    let oldModels: [any PersistentModel.Type] = [
      FoodItem.self, DiaryEntry.self, UserProfile.self, SavedMeal.self, SavedMealItem.self,
    ]
    func open(_ models: [any PersistentModel.Type]) throws -> ModelContainer {
      let schema = Schema(models)
      return try ModelContainer(
        for: schema,
        configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
    }
    do {
      let oldDatabase = try open(oldModels)
      let context = oldDatabase.mainContext
      let food = FoodItem(
        name: "Migration food", calories: 80, proteinGrams: 4,
        carbGrams: 12, fatGrams: 2, servingDescription: "1 serving")
      context.insert(food)
      context.insert(DiaryEntry(date: .now, mealType: .lunch, foodItem: food, quantity: 1.5))
      context.insert(SavedMeal(name: "Existing recipe"))
      try context.save()
      withExtendedLifetime(oldDatabase) {}
    }
    let database = try open(oldModels + [TrainingDayPlan.self, SavedRestaurantOrder.self])
    let context = database.mainContext
    let entries = try context.fetch(FetchDescriptor<DiaryEntry>())
    #expect(entries.count == 1)
    #expect(entries.first?.foodItem?.name == "Migration food")
    #expect(entries.first?.calories == 120)
    #expect(try context.fetch(FetchDescriptor<SavedMeal>()).first?.name == "Existing recipe")
    #expect(try context.fetchCount(FetchDescriptor<TrainingDayPlan>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<SavedRestaurantOrder>()) == 0)
  }

  @Test func invalidTargetsAndWriteFailureDoNotChangeSavedPlans() throws {
    enum Failure: Error { case refused }
    let database = try ModelContainer(
      for: TrainingDayPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let context = database.mainContext
    let date = Date.now
    try TrainingDayPlanEditor.save(
      kind: .lifting, targets: lifting, date: date, calendar: calendar, coefficient: .plusFive,
      in: context)
    #expect(throws: EnergyTargetError.belowCalorieFloor(minimum: 1500)) {
      try TrainingDayPlanEditor.save(
        kind: .rest, targets: MacroTotals(calories: 1000, protein: 100, carbs: 100, fat: 40),
        date: date, calendar: calendar, coefficient: .plusFive, in: context)
    }
    #expect(throws: Failure.refused) {
      try TrainingDayPlanEditor.save(
        kind: .rest, targets: rest, date: date, calendar: calendar, coefficient: .plusFive,
        in: context, persist: { _ in throw Failure.refused })
    }
    let records = try context.fetch(FetchDescriptor<TrainingDayPlan>())
    #expect(records.count == 2)
    #expect(records.allSatisfy { $0.kind == .lifting && $0.targets == lifting })
  }
}
