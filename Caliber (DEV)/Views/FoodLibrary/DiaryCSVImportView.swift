import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct DiaryCSVImportView: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.modelContext) private var context
  @EnvironmentObject private var runtime: FoundationRuntime
  @State private var choosingFile = false
  @State private var confirming = false
  @State private var data: Data?
  @State private var preview: DiaryCSVImport.Preview?
  @State private var message: String?

  var body: some View {
    List {
      Section {
        Button("Choose CSV File", systemImage: "doc.badge.plus") { choosingFile = true }
          .frame(minHeight: 48)
          .accessibilityIdentifier("chooseDiaryCSV")
        DisclosureGroup("CSV format") {
          Text(verbatim: DiaryCSVImport.header)
            .font(.footnote.monospaced())
            .textSelection(.enabled)
          Text(
            "Use UTF-8, a unique UUID per diary entry, local dates (YYYY-MM-DD), and a period for decimals. Enter calories and grams per serving. Quantity scales those values."
          )
          .font(.footnote)
        }
        if let message {
          Text(message).font(.callout)
            .accessibilityIdentifier("diaryCSVMessage")
        }
      } footer: {
        Text("Preview up to 500 local diary entries. You choose when to save the ready rows.")
      }

      if let preview {
        Section {
          Text("\(preview.rows.count) ready · \(preview.issues.count) need attention")
            .accessibilityIdentifier("diaryCSVPreviewSummary")
          if !preview.rows.isEmpty {
            Button("Import \(preview.rows.count) Entries") { confirming = true }
              .buttonStyle(.heliosPrimary)
              .accessibilityIdentifier("reviewDiaryCSVImport")
          }
        } header: {
          Text("Preview")
        }
        if !preview.issues.isEmpty {
          Section("Rows to review") {
            ForEach(preview.issues) { issue in
              VStack(alignment: .leading, spacing: 4) {
                Text("Record \(issue.id)").font(.headline)
                Text(issue.message).font(.subheadline)
              }
              .accessibilityElement(children: .combine)
            }
          }
        }
        if !preview.rows.isEmpty {
          Section("Ready to import") {
            ForEach(preview.rows) { row in
              VStack(alignment: .leading, spacing: 4) {
                Text(row.name).font(.headline)
                Text(
                  "\(row.date, format: .dateTime.year().month().day()) · \(row.meal.displayName)"
                )
                .font(.subheadline)
                Text("\(row.quantity, format: .number) × \(row.serving)").font(.subheadline)
                if !runtime.settings.hideNumbers {
                  Text(
                    "\(row.nutrition.calories, format: .number) kcal · \(row.nutrition.protein, format: .number) g protein · \(row.nutrition.carbs, format: .number) g carbs · \(row.nutrition.fat, format: .number) g fat per serving"
                  )
                  .font(.footnote)
                }
              }
              .accessibilityElement(children: .combine)
            }
          }
        }
      }
    }
    .caliberScreen()
    .navigationTitle("Import Diary CSV")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(.visible, for: .navigationBar)
    .fileImporter(isPresented: $choosingFile, allowedContentTypes: [.commaSeparatedText]) {
      result in
      preview = nil
      data = nil
      message = nil
      do {
        let file = try DiaryCSVImport.read(result.get())
        preview = try DiaryCSVImport.preview(file, calendar: calendar, in: context)
        data = file
      } catch {
        message =
          (error as? DiaryCSVImport.Failure)?.localizedDescription
          ?? DiaryCSVImport.Failure.unreadable.localizedDescription
      }
    }
    .confirmationDialog("Add the reviewed entries to your diary?", isPresented: $confirming) {
      Button("Import Entries", action: save)
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("Rows marked for review will be skipped.")
    }
  }

  private func save() {
    guard let preview else { return }
    do {
      let count = try DiaryCSVImport.save(preview, in: context)
      message = String(localized: "Imported \(count) diary entries.")
      data = nil
      self.preview = nil
    } catch {
      if (error as? DiaryCSVImport.Failure) == .previewChanged, let data {
        self.preview = try? DiaryCSVImport.preview(data, calendar: calendar, in: context)
      }
      message =
        (error as? DiaryCSVImport.Failure)?.localizedDescription
        ?? String(localized: "Could not save the imported entries. Try again.")
    }
  }
}
