import Foundation
import SwiftData
import Testing

@testable import Caliber__DEV_

@MainActor
struct DiaryCSVImportTests {
  private let id = "6C960BED-2C49-4333-B704-E404DAFF089D"
  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    return calendar
  }

  private func store() throws -> ModelContainer {
    let schema = Schema([DiaryEntry.self, FoodItem.self])
    return try ModelContainer(
      for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
  }

  private func csv(_ rows: [String]) -> Data {
    Data(([DiaryCSVImport.header] + rows).joined(separator: "\r\n").utf8)
  }

  @Test func previewIsReadOnlyAndCommitPreservesExactPortionAndIdentity() throws {
    let container = try store()
    let context = container.mainContext
    let file = csv([
      #"\#(id),2025-02-04,lunch,"Chicken, ""smoked""",1 plate,1.25,200,10,25,3"#
    ])
    let preview = try DiaryCSVImport.preview(file, calendar: calendar, in: context)
    #expect(preview.issues.isEmpty)
    #expect(preview.rows.first?.name == "Chicken, \"smoked\"")
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
    #expect(try DiaryCSVImport.save(preview, in: context) == 1)
    let entry = try #require(context.fetch(FetchDescriptor<DiaryEntry>()).first)
    #expect(entry.id.uuidString == id && entry.mealType == .lunch)
    #expect(entry.calories == 250 && entry.protein == 12.5)
    #expect(entry.carbs == 31.25 && entry.fat == 3.75)
    #expect(calendar.component(.hour, from: entry.date) == 0)

    let repeated = try DiaryCSVImport.preview(file, calendar: calendar, in: context)
    #expect(repeated.rows.isEmpty && repeated.issues.count == 1)
    #expect(throws: DiaryCSVImport.Failure.previewChanged) {
      try DiaryCSVImport.save(preview, in: context)
    }
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 1)
  }

  @Test func invalidRowsAndDuplicateIDsAreReported() throws {
    let container = try store()
    let valid = "\(id),2025-02-04,lunch,Food,1 plate,1.25,200,10,25,3"
    let file = csv([
      valid, valid,
      "\(UUID()),2025-02-30,lunch,Food,1 plate,1.25,200,10,25,3",
      "\(UUID()),2025-02-04,lunch,Food,1 plate,0,200,10,25,3",
      "\(UUID()),2025-02-04,lunch,Food,1 plate,1.25,200,,25,3",
    ])
    let preview = try DiaryCSVImport.preview(file, calendar: calendar, in: container.mainContext)
    #expect(preview.rows.count == 1)
    #expect(preview.issues.map(\.id) == [3, 4, 5, 6])
    #expect(throws: DiaryCSVImport.Failure.malformedCSV) {
      try DiaryCSVImport.preview(csv(["\"unclosed"]), calendar: calendar, in: container.mainContext)
    }
    #expect(throws: DiaryCSVImport.Failure.tooLarge) {
      try DiaryCSVImport.preview(
        Data(count: DiaryCSVImport.maxBytes + 1), calendar: calendar, in: container.mainContext)
    }
  }

  @Test func failedWriteRollsBackNewEntriesAndFood() throws {
    struct FailedSave: Error {}
    let container = try store()
    let context = container.mainContext
    let file = csv(["\(id),2025-02-04,lunch,Food,1 plate,1.25,200,10,25,3"])
    let preview = try DiaryCSVImport.preview(file, calendar: calendar, in: context)
    #expect(throws: FailedSave.self) {
      try DiaryCSVImport.save(preview, in: context) { _ in throw FailedSave() }
    }
    #expect(try context.fetchCount(FetchDescriptor<DiaryEntry>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<FoodItem>()) == 0)
  }
}
