import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

/// Exact diary shape before the optional cooked-batch link.
private enum PreviousDiaryStore: VersionedSchema {
  static let versionIdentifier = Schema.Version(1, 0, 0)
  static var models: [any PersistentModel.Type] { [DiaryEntry.self, FoodItem.self] }

  @Model
  final class DiaryEntry {
    var id: UUID
    var date: Date
    var mealType: MealType = MealType.snack
    var foodItem: FoodItem?
    var quantity: Double
    var note: String?

    init(food: FoodItem, date: Date) {
      id = UUID()
      self.date = date
      mealType = .dinner
      foodItem = food
      quantity = 1.25
      note = "Original diary note"
    }
  }
}

@MainActor @Test
func nextWaveMigratesExistingDiaryWithoutChangingNutrition() throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: directory) }
  let url = directory.appendingPathComponent("Diary.store")
  let date = Date(timeIntervalSince1970: 1_795_900_000)

  let originalID = try autoreleasepool {
    let schema = Schema(versionedSchema: PreviousDiaryStore.self)
    let store = try ModelContainer(
      for: schema,
      configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
    let context = ModelContext(store)
    let food = FoodItem(
      name: "Earlier meal", calories: 200, proteinGrams: 10,
      carbGrams: 25, fatGrams: 3, servingDescription: "1 plate")
    let entry = PreviousDiaryStore.DiaryEntry(food: food, date: date)
    context.insert(food)
    context.insert(entry)
    try context.save()
    return entry.id
  }
  let schema = Schema([
    DiaryEntry.self, FoodItem.self, CookedRecipeBatch.self, PersonalBarcodeFood.self,
    DinnerSwapPlan.self,
  ])
  let store = try ModelContainer(
    for: schema,
    configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
  let context = ModelContext(store)
  let entry = try #require(context.fetch(FetchDescriptor<DiaryEntry>()).first)
  #expect(entry.id == originalID && entry.date == date)
  #expect(entry.cookedBatchID == nil)
  #expect(entry.mealType == .dinner && entry.note == "Original diary note")
  #expect(entry.calories == 250 && entry.protein == 12.5)
  #expect(try context.fetchCount(FetchDescriptor<CookedRecipeBatch>()) == 0)
  #expect(try context.fetchCount(FetchDescriptor<PersonalBarcodeFood>()) == 0)
  #expect(try context.fetchCount(FetchDescriptor<DinnerSwapPlan>()) == 0)
}
