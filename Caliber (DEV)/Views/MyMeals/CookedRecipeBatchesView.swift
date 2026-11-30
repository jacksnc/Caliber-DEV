import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI
import UIKit

/// A dated serving draft opened from Today or Fuel.
struct CookedBatchLogRequest: Identifiable {
  let id = UUID()
  let batch: CookedRecipeBatch
  let mealType: MealType
  let date: Date
}

struct CookedBatchQuickLogButton: View {
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @Query(
    filter: #Predicate<CookedRecipeBatch> { $0.finishedAt == nil },
    sort: \CookedRecipeBatch.createdAt, order: .reverse)
  private var activeBatches: [CookedRecipeBatch]
  @Query(
    filter: #Predicate<DiaryEntry> { $0.cookedBatchID != nil }, sort: \DiaryEntry.date,
    order: .reverse)
  private var servings: [DiaryEntry]
  let date: Date
  let showsCard: Bool
  let open: (CookedBatchLogRequest) -> Void

  init(date: Date, showsCard: Bool = false, open: @escaping (CookedBatchLogRequest) -> Void) {
    self.date = date
    self.showsCard = showsCard
    self.open = open
  }

  var body: some View {
    if !runtime.settings.hideNumbers, let next = availableBatch {
      let batch = next.batch
      let amount = CookedBatchText.amount(next.remaining, batch.basis.unitLabel, locale)
      Button {
        let lastMeal = servings.first { $0.cookedBatchID == batch.id }?.mealType
        open(CookedBatchLogRequest(batch: batch, mealType: lastMeal ?? .lunch, date: date))
      } label: {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Log a Batch Serving").heliosFont(.bodyStrong)
            Text("\(batch.recipeName) · \(amount) left")
              .heliosFont(.footnote)
              .foregroundStyle(theme.palette.text.secondary.color)
          }
          .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "scalemass")
            .foregroundStyle(theme.palette.accent.base.color)
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .padding(.horizontal, showsCard ? 16 : 0)
        .background {
          if showsCard { GlassBackground(level: .base, cornerRadius: 16) }
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("cookedBatchQuickLog")
    }
  }

  /// Empty and finished batches remain manageable in My Meals.
  private var availableBatch: (batch: CookedRecipeBatch, remaining: Double)? {
    for batch in activeBatches {
      let remaining = CookedRecipeBatchEditor.usage(for: batch, entries: servings).remaining
      if remaining > 0 { return (batch, remaining) }
    }
    return nil
  }
}

extension View {
  func cookedBatchQuickLog(
    _ request: Binding<CookedBatchLogRequest?>, onDismiss: @escaping () -> Void = {}
  ) -> some View {
    modifier(CookedBatchQuickLogPresenter(request: request, onDismiss: onDismiss))
  }
}

/// Confirm a successful write after the sheet has returned focus to Today or Fuel.
private struct CookedBatchQuickLogPresenter: ViewModifier {
  @Binding var request: CookedBatchLogRequest?
  let onDismiss: () -> Void
  @State private var savedMeal: MealType?
  @State private var toast: HeliosToast?

  func body(content: Content) -> some View {
    content
      .heliosToast($toast)
      .sheet(item: $request, onDismiss: complete) { request in
        CookedBatchQuickLogSheet(request: request) { savedMeal = $0 }
      }
  }

  private func complete() {
    if let meal = savedMeal {
      savedMeal = nil
      toast = HeliosToast(
        message: String(localized: "Added to \(meal.displayName)"), haptic: .mealLogged)
    }
    onDismiss()
  }
}

private struct CookedBatchQuickLogSheet: View {
  @Environment(\.dismiss) private var dismiss
  let request: CookedBatchLogRequest
  let onSaved: (MealType) -> Void

  var body: some View {
    NavigationStack {
      CookedBatchDetailView(
        batch: request.batch, mealType: request.mealType, date: request.date,
        onQuickLogSaved: onSaved
      )
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      }
    }
    .defersExternalWidgetNavigation()
  }
}

/// Every cooked batch, including batches whose saved recipe was later deleted.
struct CookedRecipeBatchesView: View {
  @Environment(\.locale) private var locale
  @Query(sort: \CookedRecipeBatch.createdAt, order: .reverse) private var batches:
    [CookedRecipeBatch]
  @Query(filter: #Predicate<DiaryEntry> { $0.cookedBatchID != nil }) private var linked:
    [DiaryEntry]
  let mealType: MealType
  let date: Date

  var body: some View {
    List {
      Group {
        if batches.isEmpty {
          ContentUnavailableView(
            "No Cooked Batches", systemImage: "scalemass",
            description: Text(
              "Swipe right on a saved recipe in My Meals and choose Start Batch after you cook it.")
          )
        }
        section("Active", batches.filter { $0.finishedAt == nil })
        section("Finished", batches.filter { $0.finishedAt != nil })
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle("Cooked Batches")
  }

  @ViewBuilder private func section(_ title: String, _ rows: [CookedRecipeBatch]) -> some View {
    if !rows.isEmpty {
      Section(title) {
        ForEach(rows) { batch in
          NavigationLink {
            CookedBatchDetailView(batch: batch, mealType: mealType, date: date)
          } label: {
            VStack(alignment: .leading, spacing: 4) {
              Text(batch.recipeName)
              Text(CookedBatchText.summary(batch, usage(batch), locale: locale))
                .font(.footnote).foregroundStyle(.secondary)
            }.frame(minHeight: 48)
          }
          .accessibilityIdentifier("cookedBatch-" + batch.id.uuidString)
        }
      }
    }
  }

  private func usage(_ batch: CookedRecipeBatch) -> CookedBatchUsage {
    CookedRecipeBatchEditor.usage(for: batch, entries: linked)
  }
}

/// State of one batch, a reviewed log action, and shared/discarded corrections.
struct CookedBatchDetailView: View {
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  let batch: CookedRecipeBatch
  private let onQuickLogSaved: ((MealType) -> Void)?
  private var quickLog: Bool { onQuickLogSaved != nil }
  @Query private var entries: [DiaryEntry]
  @State private var mealType: MealType
  @State private var date: Date
  @State private var amount = ""
  @State private var shared: String
  @State private var discarded: String
  @State private var status: String?
  @State private var error: String?

  init(
    batch: CookedRecipeBatch, mealType: MealType, date: Date,
    onQuickLogSaved: ((MealType) -> Void)? = nil
  ) {
    self.batch = batch
    self.onQuickLogSaved = onQuickLogSaved
    let batchID: UUID? = batch.id
    _entries = Query(
      filter: #Predicate<DiaryEntry> { $0.cookedBatchID == batchID },
      sort: \DiaryEntry.date)
    _mealType = State(initialValue: mealType)
    _date = State(initialValue: date)
    _shared = State(initialValue: NutritionInput.format(batch.sharedAmount))
    _discarded = State(initialValue: NutritionInput.format(batch.discardedAmount))
  }

  private var usage: CookedBatchUsage {
    CookedRecipeBatchEditor.usage(for: batch, entries: entries)
  }
  private var unit: String { batch.basis.unitLabel }
  private var amountValue: Double? { NutritionInput.quantity(amount, locale: locale) }
  private var exceedsRemaining: Bool {
    guard let amountValue else { return false }
    return CookedRecipeBatchEditor.exceeds(usage.used + amountValue, usage.total)
  }
  private var review: MacroTotals? {
    guard let amountValue, !exceedsRemaining else { return nil }
    let totals = batch.perUnit.scaled(by: amountValue)
    return totals.isValid ? totals : nil
  }

  var body: some View {
    Form {
      Group {
        if quickLog {
          Section {
            remainingText
          } footer: {
            Text("Based on servings, shared food and discarded food you recorded.")
          }
          if batch.finishedAt != nil {
            Section { Text("This batch is finished. Reopen it in My Meals to log a serving.") }
          }
        } else {
          stateSection
        }
        if batch.finishedAt == nil { logSection }
        if !quickLog {
          correctionSection
          servingsSection
          Section {
            Button(batch.finishedAt == nil ? "Finish Batch" : "Reopen Batch") {
              perform {
                try CookedRecipeBatchEditor.setFinished(
                  batch.finishedAt == nil, batch: batch, in: context)
                return nil
              }
            }
            .frame(minHeight: 48)
            .accessibilityIdentifier("cookedBatchFinish")
          } footer: {
            Text("Finishing hides the batch from Active. Logged servings stay in your diary.")
          }
        }
        if let status {
          Section {
            Label(status, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
              .accessibilityIdentifier("cookedBatchStatus")
          }
        }
        if let error { Section { Text(error).foregroundStyle(.red) } }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle(batch.recipeName)
    .toolbar {
      ToolbarItem(placement: .keyboard) {
        Button("Done") {
          UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .accessibilityIdentifier("cookedBatchKeyboardDone")
      }
    }
  }

  private var remainingText: some View {
    Text("\(CookedBatchText.amount(usage.remaining, unit, locale)) left")
      .font(.headline)
      .accessibilityIdentifier("cookedBatchRemaining")
  }

  private var stateSection: some View {
    Section {
      remainingText
      LabeledContent("Batch", value: CookedBatchText.amount(usage.total, unit, locale))
      LabeledContent("Eaten", value: CookedBatchText.amount(usage.eaten, unit, locale))
      LabeledContent("Shared", value: CookedBatchText.amount(usage.shared, unit, locale))
      LabeledContent("Discarded", value: CookedBatchText.amount(usage.discarded, unit, locale))
      if usage.excess > 0 {
        Text(
          "Logged, shared and discarded amounts are \(CookedBatchText.amount(usage.excess, unit, locale)) more than this batch. Lower a serving in the diary or correct the shared and discarded amounts below."
        )
        .font(.footnote).foregroundStyle(.red)
        .accessibilityIdentifier("cookedBatchExcess")
      }
    } header: {
      Text("What's Left")
    } footer: {
      Text(
        "\(batch.basis.displayName) and whole-batch nutrition (\(NutritionInput.format(batch.calories, locale: locale)) cal) were saved when this batch started \(batch.createdAt.formatted(date: .abbreviated, time: .omitted)). Editing or deleting the recipe doesn't change them."
      )
    }
  }

  private var logSection: some View {
    Section {
      RecipeNumberField(
        batch.basis == .cookedGrams ? "Cooked weight (g)" : "Portions",
        text: $amount, identifier: "cookedBatchAmount")
      if let review, let amountValue {
        Text("\(NutritionInput.format(review.calories, locale: locale)) calories")
          .font(.headline).accessibilityIdentifier("cookedBatchReviewCalories")
        FoodEntryPass2MacroSummaryRow(totals: review)
        Text(
          "Leaves \(CookedBatchText.amount(max(0, usage.remaining - amountValue), unit, locale))."
        )
        .font(.footnote).foregroundStyle(.secondary)
      } else if exceedsRemaining {
        Text("Only \(CookedBatchText.amount(usage.remaining, unit, locale)) is left.")
          .font(.footnote).foregroundStyle(.red)
      }
      Picker("Meal", selection: $mealType) {
        ForEach(MealType.allCases) { Text($0.displayName).tag($0) }
      }
      .accessibilityIdentifier("cookedBatchMeal")
      if quickLog {
        LabeledContent("Diary date", value: date.formatted(date: .abbreviated, time: .omitted))
          .accessibilityIdentifier("cookedBatchQuickLogDate")
      } else {
        DatePicker("Date", selection: $date, displayedComponents: .date)
          .accessibilityIdentifier("cookedBatchDate")
      }
      Button("Add to Diary") {
        guard let amountValue else { return }
        perform {
          try CookedRecipeBatchEditor.log(
            amount: amountValue, from: batch, date: date, mealType: mealType, in: context)
          amount = ""
          if let onQuickLogSaved {
            onQuickLogSaved(mealType)
            dismiss()
          }
          return "Added to \(mealType.displayName)"
        }
      }
      .buttonStyle(.heliosPrimary)
      .disabled(review == nil)
      .accessibilityIdentifier("cookedBatchLog")
    } header: {
      Text("Log a Serving")
    } footer: {
      Text("Review the amount before adding it. Diary edits and deletions update this batch.")
    }
  }

  private var correctionSection: some View {
    Section {
      RecipeNumberField("Shared (\(unit))", text: $shared, identifier: "cookedBatchShared")
      RecipeNumberField(
        "Discarded (\(unit))", text: $discarded, identifier: "cookedBatchDiscarded")
      Button("Save Shared and Discarded") {
        guard let sharedValue = NutritionInput.number(shared, locale: locale),
          let discardedValue = NutritionInput.number(discarded, locale: locale)
        else {
          error = CookedRecipeBatchEditor.BatchError.invalidAmount.localizedDescription
          return
        }
        perform {
          try CookedRecipeBatchEditor.record(
            shared: sharedValue, discarded: discardedValue, for: batch, in: context)
          return "Batch updated"
        }
      }
      .frame(minHeight: 48)
      .accessibilityIdentifier("cookedBatchSaveCorrections")
    } header: {
      Text("Shared or Discarded")
    } footer: {
      Text("These amounts aren't added to your diary. Enter the corrected total to fix a mistake.")
    }
  }

  @ViewBuilder private var servingsSection: some View {
    if !entries.isEmpty {
      Section("Logged Servings") {
        ForEach(entries) { entry in
          LabeledContent(
            "\(entry.date.formatted(date: .abbreviated, time: .omitted)) · \(entry.mealType.displayName)",
            value: CookedBatchText.amount(entry.quantity, unit, locale))
        }
      }
    }
  }

  /// Runs one editor write and shows its result. Each editor undoes only its
  /// own change on failure, so other unsaved work in the app is kept.
  private func perform(_ action: () throws -> String?) {
    do {
      status = try action()
      error = nil
    } catch {
      status = nil
      self.error = error.localizedDescription
    }
  }
}

/// Starts a batch from one complete saved recipe. The cooked weight or portion
/// count must be entered for this cook; it is never prefilled or inferred.
struct StartCookedBatchView: View {
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  let meal: SavedMeal
  @State private var basis: CookedBatchBasis = .cookedGrams
  @State private var total = ""
  @State private var error: String?

  private var nutrition: MacroTotals? { try? RecipeEditor.batch(for: meal).totals }

  var body: some View {
    NavigationStack {
      Form {
        Group {
          Section {
            if let nutrition {
              Text("\(NutritionInput.format(nutrition.calories, locale: locale)) calories")
                .font(.headline)
              FoodEntryPass2MacroSummaryRow(totals: nutrition)
            } else {
              Text("Edit this recipe so every ingredient has complete nutrition first.")
                .foregroundStyle(.red)
            }
          } header: {
            Text("Whole Recipe")
          } footer: {
            Text("The batch keeps this nutrition and name even if you edit the recipe later.")
          }
          Section {
            Picker("Divide by", selection: $basis) {
              ForEach(CookedBatchBasis.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("cookedBatchBasis")
            RecipeNumberField(
              basis == .cookedGrams ? "Measured cooked weight (g)" : "Number of portions",
              text: $total, identifier: "cookedBatchTotal")
          } header: {
            Text("This Cook")
          } footer: {
            Text(
              basis == .cookedGrams
                ? "Weigh the finished batch without the pot."
                : "Count the portions you divided this batch into.")
          }
          if let error { Section { Text(error).foregroundStyle(.red) } }
        }
        .listRowBackground(CaliberRowBackground())
      }
      .caliberScreen()
      .navigationTitle("Start Batch")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Start", action: start)
            .disabled(nutrition == nil || NutritionInput.quantity(total, locale: locale) == nil)
            .accessibilityIdentifier("cookedBatchStart")
        }
      }
      .onChange(of: basis) { _, _ in total = "" }
    }
  }

  private func start() {
    guard let value = NutritionInput.quantity(total, locale: locale) else { return }
    do {
      try CookedRecipeBatchEditor.start(from: meal, basis: basis, total: value, in: context)
      dismiss()
    } catch {
      self.error = "This batch could not be started. \(error.localizedDescription)"
    }
  }
}

enum CookedBatchText {
  static func amount(_ value: Double, _ unit: String, _ locale: Locale) -> String {
    let rounded = (value * 100).rounded() / 100
    return "\(NutritionInput.format(rounded, locale: locale)) \(unit)"
  }

  static func summary(_ batch: CookedRecipeBatch, _ usage: CookedBatchUsage, locale: Locale)
    -> String
  {
    let unit = batch.basis.unitLabel
    let state =
      usage.excess > 0
      ? "Over by \(amount(usage.excess, unit, locale))"
      : "\(amount(usage.remaining, unit, locale)) of \(amount(usage.total, unit, locale)) left"
    return "\(state) · started \(batch.createdAt.formatted(date: .abbreviated, time: .omitted))"
  }
}
