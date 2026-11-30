import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

private final class NextWaveMigrationFixture {}

@MainActor @Test
func nextWaveMigratesExistingDiaryWithoutChangingNutrition() throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: directory) }
  let url = directory.appendingPathComponent("Diary.store")
  let date = Date(timeIntervalSince1970: 1_795_900_000)
  let originalID = UUID(uuidString: "141150BA-A8CE-4A5F-936B-EE941A9D1E70")
  // The prior schema was written in a separate run. iOS 27.0 can resolve the
  // wrong model type if both versions of DiaryEntry are instantiated in this process.
  let bundle = Bundle(for: NextWaveMigrationFixture.self)
  let fixture = try #require(
    bundle.url(forResource: "DiaryBeforeCookedBatch", withExtension: "sqlite")
      ?? bundle.url(
        forResource: "DiaryBeforeCookedBatch", withExtension: "sqlite", subdirectory: "Fixtures"))
  try FileManager.default.copyItem(at: fixture, to: url)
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
  #expect(entry.carbs == 31.25 && entry.fat == 3.75)
  #expect(try context.fetchCount(FetchDescriptor<CookedRecipeBatch>()) == 0)
  #expect(try context.fetchCount(FetchDescriptor<PersonalBarcodeFood>()) == 0)
  #expect(try context.fetchCount(FetchDescriptor<DinnerSwapPlan>()) == 0)
}
