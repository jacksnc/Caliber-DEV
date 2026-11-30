import Foundation
import SwiftData

/// Local intake for the beta diary interchange format, with a unique ID per entry.
@MainActor
enum DiaryCSVImport {
  static let header = "id,date,meal,food,serving,quantity,kcal,protein_g,carbs_g,fat_g"
  static let maxBytes = 512 * 1024
  static let maxRows = 500

  struct Row: Identifiable {
    let id: UUID
    let line: Int
    let date: Date
    let meal: MealType
    let name: String
    let serving: String
    let quantity: Double
    let nutrition: MacroTotals
  }

  struct Issue: Identifiable, Error {
    let id: Int
    let message: String
  }

  struct Preview {
    let rows: [Row]
    let issues: [Issue]
  }

  enum Failure: LocalizedError, Equatable {
    case unreadable, tooLarge, wrongHeader, tooManyRows, malformedCSV, pendingEdits, previewChanged

    var errorDescription: String? {
      switch self {
      case .unreadable: "Choose a readable UTF-8 CSV file."
      case .tooLarge: "Choose a CSV file up to 512 KB."
      case .wrongHeader: "The header must match the Caliber diary CSV format."
      case .tooManyRows: "Import up to 500 rows per file."
      case .malformedCSV: "The CSV has an invalid quoted field."
      case .pendingEdits: "Finish saving your other changes before importing."
      case .previewChanged:
        "Some entries already exist. Review the updated preview before importing."
      }
    }
  }

  static func read(_ url: URL) throws -> Data {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    var data = Data()
    while data.count <= maxBytes {
      guard let chunk = try file.read(upToCount: maxBytes + 1 - data.count), !chunk.isEmpty
      else { return data }
      data.append(chunk)
    }
    throw Failure.tooLarge
  }

  static func preview(
    _ data: Data, calendar: Calendar, now: Date = .now, in context: ModelContext
  ) throws -> Preview {
    guard data.count <= maxBytes else { throw Failure.tooLarge }
    guard let text = String(data: data, encoding: .utf8) else { throw Failure.unreadable }
    let records = try parse(text)
    let columns = header.components(separatedBy: ",")
    guard let first = records.first, first == columns else { throw Failure.wrongHeader }
    guard records.count - 1 <= maxRows else { throw Failure.tooManyRows }
    var issues: [Issue] = []
    var rows: [Row] = []
    var seen = Set<UUID>()
    for (index, fields) in records.dropFirst().enumerated() {
      let line = index + 2
      let fields = fields.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      switch validate(fields, columns: columns.count, calendar: calendar, now: now, line: line) {
      case .success(let row):
        if seen.insert(row.id).inserted {
          rows.append(row)
        } else {
          issues.append(Issue(id: line, message: "This ID already appears in the file."))
        }
      case .failure(let issue): issues.append(issue)
      }
    }
    let existing = try existingIDs(for: rows, in: context)
    let available = rows.filter { row in
      guard existing.contains(row.id) else { return true }
      issues.append(Issue(id: row.line, message: "An entry with this ID already exists."))
      return false
    }
    return Preview(rows: available, issues: issues.sorted { $0.id < $1.id })
  }

  /// Commit the reviewed subset as one save. Never replace existing diary rows.
  static func save(
    _ preview: Preview, in context: ModelContext,
    persist: (ModelContext) throws -> Void = { try $0.save() }
  ) throws -> Int {
    guard !preview.rows.isEmpty else { return 0 }
    guard !context.hasChanges else { throw Failure.pendingEdits }
    guard try existingIDs(for: preview.rows, in: context).isEmpty else {
      throw Failure.previewChanged
    }
    for row in preview.rows {
      let food = FoodItem(
        name: row.name, calories: row.nutrition.calories, proteinGrams: row.nutrition.protein,
        carbGrams: row.nutrition.carbs, fatGrams: row.nutrition.fat, servingDescription: row.serving
      )
      let entry = DiaryEntry(
        date: row.date, mealType: row.meal, foodItem: food, quantity: row.quantity)
      entry.id = row.id
      context.insert(food)
      context.insert(entry)
    }
    do {
      try persist(context)
      return preview.rows.count
    } catch {
      context.rollback()
      throw error
    }
  }

  private static func existingIDs(for rows: [Row], in context: ModelContext) throws -> Set<UUID> {
    let ids = rows.map(\.id)
    guard !ids.isEmpty else { return [] }
    let descriptor = FetchDescriptor<DiaryEntry>(predicate: #Predicate { ids.contains($0.id) })
    return Set(try context.fetch(descriptor).map(\.id))
  }

  private static func validate(
    _ fields: [String], columns: Int, calendar: Calendar, now: Date, line: Int
  ) -> Result<Row, Issue> {
    guard fields.count == columns else {
      return .failure(Issue(id: line, message: "Expected \(columns) columns."))
    }
    guard let id = UUID(uuidString: fields[0]) else {
      return .failure(Issue(id: line, message: "Use a UUID for the entry ID."))
    }
    guard let date = date(fields[1], timeZone: calendar.timeZone), date <= now else {
      return .failure(Issue(id: line, message: "Use a valid date through today (YYYY-MM-DD)."))
    }
    guard let meal = MealType(rawValue: fields[2].lowercased()) else {
      return .failure(Issue(id: line, message: "Use breakfast, lunch, dinner, or snack."))
    }
    guard
      [fields[3], fields[4]].allSatisfy({
        !$0.isEmpty && $0.count <= 160 && $0.rangeOfCharacter(from: .controlCharacters) == nil
      })
    else {
      return .failure(Issue(id: line, message: "Enter a food name and serving description."))
    }
    let values = fields[5...9].compactMap(number)
    guard values.count == 5, values[0] > 0,
      values.dropFirst().allSatisfy({ $0 * values[0] <= 1_000_000 })
    else {
      return .failure(Issue(id: line, message: "Check the quantity and all four nutrition values."))
    }
    return .success(
      Row(
        id: id, line: line, date: date, meal: meal, name: fields[3], serving: fields[4],
        quantity: values[0],
        nutrition: MacroTotals(
          calories: values[1], protein: values[2], carbs: values[3], fat: values[4])))
  }

  private static func number(_ value: String) -> Double? {
    guard value.utf8.allSatisfy({ (48...57).contains($0) || $0 == 46 }),
      let number = Double(value), number <= 1_000_000
    else { return nil }
    return number
  }

  private static func date(_ text: String, timeZone: TimeZone) -> Date? {
    let parts = text.split(separator: "-", omittingEmptySubsequences: false)
    guard parts.map(\.count) == [4, 2, 2],
      parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
      let year = Int(parts[0]), year > 0, let month = Int(parts[1]), let day = Int(parts[2])
    else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day))
    else { return nil }
    let actual = calendar.dateComponents([.year, .month, .day], from: date)
    guard actual.year == year, actual.month == month, actual.day == day else { return nil }
    return date
  }

  private enum FieldState { case unquoted, quoted, closedQuote }

  /// Quoted commas and escaped quotes are preserved. State is reset at each delimiter.
  private static func parse(_ text: String) throws -> [[String]] {
    var records: [[String]] = []
    var row: [String] = []
    var field = ""
    var state = FieldState.unquoted
    let characters = text.first == "\u{FEFF}" ? text.dropFirst() : text[...]
    for character in characters {
      if character == "\"" {
        switch state {
        case .unquoted:
          guard field.isEmpty else { throw Failure.malformedCSV }
          state = .quoted
        case .quoted: state = .closedQuote
        case .closedQuote:
          field.append(character)
          state = .quoted
        }
      } else if state == .quoted {
        field.append(character)
      } else if character == "," {
        row.append(field)
        field = ""
        state = .unquoted
      } else if character == "\r" || character == "\n" || character == "\r\n" {
        row.append(field)
        if row != [""] { records.append(row) }
        row = []
        field = ""
        state = .unquoted
      } else {
        guard state == .unquoted else { throw Failure.malformedCSV }
        field.append(character)
      }
    }
    guard state != .quoted else { throw Failure.malformedCSV }
    if !row.isEmpty || !field.isEmpty {
      row.append(field)
      records.append(row)
    }
    return records
  }
}
