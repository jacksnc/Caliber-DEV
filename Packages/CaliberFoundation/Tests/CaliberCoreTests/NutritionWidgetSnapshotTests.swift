import Foundation
import Testing

@testable import CaliberCore

private let widgetZone = TimeZone(identifier: "America/New_York")!
private let widgetValues = NutritionWidgetValues(
  calories: 130, proteinGrams: 20, carbohydrateGrams: 6, fatGrams: 3)
private func widgetDate(_ string: String) -> Date { ISO8601DateFormatter().date(from: string)! }

@Test func widgetDefaultsArePrivateAndContainNoNutrition() throws {
  let snapshot = NutritionWidgetSnapshot.privateSnapshot(at: .now)
  #expect(snapshot.nutrition == nil)
  #expect(snapshot.displayState(at: .now) == .private)
  let data = try JSONEncoder().encode(snapshot)
  #expect(!String(decoding: data, as: UTF8.self).contains("calories"))
}

@Test func widgetRoundTripPreservesReportedCaloriesAndExactExpiry() throws {
  let now = widgetDate("2026-11-01T17:00:00Z")
  let snapshot = NutritionWidgetSnapshot.daily(
    nutrition: widgetValues, at: now, timeZone: widgetZone)
  let copy = try JSONDecoder().decode(
    NutritionWidgetSnapshot.self, from: JSONEncoder().encode(snapshot))
  #expect(copy == snapshot)
  #expect(copy.nutrition?.calories == 130)  // Not 4P + 4C + 9F (131).
  #expect(copy.displayState(at: now, timeZone: widgetZone) == .current)
  #expect(copy.displayState(at: copy.expiresAt, timeZone: widgetZone) == .stale)
  #expect(copy.displayState(at: now.addingTimeInterval(-1), timeZone: widgetZone) == .stale)
  #expect(copy.displayState(at: now, timeZone: TimeZone(secondsFromGMT: 0)!) == .stale)
}

@Test(arguments: ["2026-03-09T03:50:00Z", "2026-11-02T04:50:00Z"])
func widgetExpiresAtLocalMidnightAcrossDST(_ text: String) {
  let now = widgetDate(text)
  let snapshot = NutritionWidgetSnapshot.daily(
    nutrition: widgetValues, at: now, timeZone: widgetZone)
  #expect(snapshot.expiresAt.timeIntervalSince(now) == 600)
  #expect(snapshot.displayState(at: now, timeZone: widgetZone) == .current)
  #expect(snapshot.displayState(at: snapshot.expiresAt, timeZone: widgetZone) == .stale)
}

@Test(arguments: [-1.0, Double.nan, Double.infinity])
func widgetRejectsInvalidNutrition(_ value: Double) {
  let now = Date.now
  let snapshot = NutritionWidgetSnapshot.daily(
    nutrition: .init(calories: value, proteinGrams: 0, carbohydrateGrams: 0, fatGrams: 0),
    at: now, timeZone: widgetZone)
  #expect(snapshot.displayState(at: now, timeZone: widgetZone) == .unavailable)
}

@Test func widgetRejectsTamperedDecodedDatesAndZones() {
  let now = widgetDate("2026-11-01T17:00:00Z")
  for zone in [widgetZone.identifier, "invalid-zone"] {
    let snapshot = NutritionWidgetSnapshot(
      generatedAt: now, expiresAt: now.addingTimeInterval(86400), dayStart: now,
      timeZoneIdentifier: zone, nutrition: widgetValues)
    #expect(snapshot.displayState(at: now, timeZone: widgetZone) == .unavailable)
  }
}

@Test func widgetReadsTotalsOnlySnapshotsAndRevokesGoalsWithoutChangingTotals() throws {
  let now = widgetDate("2026-11-01T17:00:00Z")
  let optedIn = NutritionWidgetSnapshot.daily(
    nutrition: widgetValues, macroGoals: .init(protein: 120, carbs: 0, fat: 60),
    at: now, timeZone: widgetZone)
  #expect(optedIn.macroGoals?.protein == 120)
  #expect(optedIn.macroGoals?.carbs == nil)
  #expect(optedIn.displayState(at: now, timeZone: widgetZone) == .current)
  #expect(optedIn.displayState(at: optedIn.expiresAt, timeZone: widgetZone) == .stale)

  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: directory) }
  let store = NutritionWidgetSnapshotStore(directory: directory)
  try store.write(optedIn)
  #expect(store.read() == optedIn)
  let totalsOnly = NutritionWidgetSnapshot.daily(
    nutrition: widgetValues, at: now, timeZone: widgetZone)
  try store.write(totalsOnly)
  let data = try Data(contentsOf: directory.appendingPathComponent("nutrition-widget-v1.json"))
  #expect(!String(decoding: data, as: UTF8.self).contains("macroGoals"))
  #expect(store.read()?.macroGoals == nil)
  #expect(store.read()?.nutrition == widgetValues)
}

@Test func widgetRejectsInvalidDecodedGoals() throws {
  let now = widgetDate("2026-11-01T17:00:00Z")
  let snapshot = NutritionWidgetSnapshot.daily(
    nutrition: widgetValues, at: now, timeZone: widgetZone)
  let data = try JSONEncoder().encode(snapshot)
  var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
  json["macroGoals"] = ["protein": -120]
  let corrupted = try JSONDecoder().decode(
    NutritionWidgetSnapshot.self, from: JSONSerialization.data(withJSONObject: json))
  #expect(corrupted.displayState(at: now, timeZone: widgetZone) == .unavailable)
}
