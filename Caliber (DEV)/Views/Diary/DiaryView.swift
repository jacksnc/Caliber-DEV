//
//  DiaryView.swift
//  Caliber (DEV)
//

import CaliberCore
import Combine
import HeliosDesign
import SwiftData
import SwiftUI

/// Shows the selected day's food diary: a running total at the top, and each entry
/// grouped under its meal (breakfast/lunch/dinner/snack).
struct DiaryView: View {
  @Binding private var widgetRequest: CaliberWidgetRequest?
  let canHandleWidgetRequest: Bool
  private let isPresentedAsSheet: Bool
  @Environment(\.calendar) private var calendar
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var modelContext
  @EnvironmentObject private var runtime: FoundationRuntime
  @Query(sort: \DiaryEntry.date) private var allEntries: [DiaryEntry]
  @Query private var profiles: [UserProfile]
  @Query private var workouts: [TrainingWorkout]
  @Environment(\.heliosTheme) private var theme
  @Environment(\.dynamicTypeSize) private var typeSize

  @State private var selectedDate: Date
  @State private var referenceDate: Date = .now
  @State private var showsNutritionDetails = false
  @State private var addFoodAfterDetails = false
  @State private var selectedMetric: DiarySummaryMetric = .calories
  @State private var expandedMealMacros: Set<MealType> = []
  @State private var mealTypePresentingSheet: MealType?
  @State private var entryBeingEdited: DiaryEntry?
  @State private var copyRequest: DiaryCopyRequest?
  @State private var repeatedEntry: DiaryEntry?
  @State private var batchToLog: CookedBatchLogRequest?
  @State private var navigationPath = NavigationPath()

  init(
    widgetRequest: Binding<CaliberWidgetRequest?> = .constant(nil),
    canHandleWidgetRequest: Bool = true,
    initialDate: Date = .now,
    isPresentedAsSheet: Bool = false
  ) {
    _widgetRequest = widgetRequest
    self.canHandleWidgetRequest = canHandleWidgetRequest
    _selectedDate = State(initialValue: initialDate)
    self.isPresentedAsSheet = isPresentedAsSheet
  }

  private var selectedDayEntries: [DiaryEntry] {
    allEntries.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
  }

  private var dailyTotals: MacroTotals {
    MacroCalculator.totals(for: selectedDayEntries)
  }

  private var hasOpenEditor: Bool {
    mealTypePresentingSheet != nil || entryBeingEdited != nil || copyRequest != nil
      || repeatedEntry != nil || batchToLog != nil
  }

  var body: some View {
    NavigationStack(path: $navigationPath) {
      diaryList
    }
    .onChange(of: widgetRequest, initial: true) { _, _ in applyWidgetRequest() }
    .onChange(of: canHandleWidgetRequest) { _, ready in
      if ready { applyWidgetRequest() }
    }
    .onChange(of: navigationPath.count) { _, depth in
      if depth <= 1 { applyWidgetRequest() }
    }
    .onChange(of: selectedDate) { _, _ in expandedMealMacros.removeAll() }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { refreshDay() }
    }
    .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
      refreshDay()
    }
    .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
      refreshDay()
    }
  }

  private var diaryList: some View {
    List {
      Group {
        Section {
          dateControls
          diaryReviewControl
          copyDayButton
          copyToTodayButton
        } header: {
          CaliberHeader(
            "Fuel", identifier: "Fuel", overline: Text("Diary"), referenceLayout: true,
            leadingSymbol: "books.vertical", leadingLabel: "Food Library",
            leadingIdentifier: "openFoodLibrary"
          ) {
            navigationPath.append(CaliberFuelDestination.library)
          }
          .caliberSectionHeader()
        }
        Section {
          daySummary
          TrainingDayPlanCard(date: selectedDate, entries: selectedDayEntries, workouts: workouts)
          CookedBatchQuickLogButton(date: selectedDate) { batchToLog = $0 }
        }
        ForEach(MealType.allCases) { meal in mealSection(meal) }
      }
      .listRowBackground(theme.palette.opaque.base.color)
    }
    .listStyle(.insetGrouped)
    .contentMargins(.top, 0, for: .scrollContent)
    .listSectionSpacing(HeliosTokens.space(6))
    .caliberScreen()
    .compactNavigationTitle("Fuel", hidesBar: !isPresentedAsSheet)
    .toolbar {
      if isPresentedAsSheet {
        ToolbarItem(placement: .cancellationAction) {
          Button("Done") { dismiss() }
            .frame(minHeight: 44)
            .accessibilityIdentifier("closeRecentDiary")
        }
      }
    }
    .profileAvatar()
    .navigationDestination(for: CaliberFuelDestination.self) { destination in
      CaliberFuelDestinationView(destination: destination)
    }
    .sheet(isPresented: $showsNutritionDetails, onDismiss: finishNutritionDetails) {
      nutritionDetails
    }
    .sheet(item: $mealTypePresentingSheet, onDismiss: applyWidgetRequest) { meal in
      NavigationStack { FoodSearchView(mealType: meal, date: selectedDate) }
    }
    .sheet(item: $copyRequest, onDismiss: applyWidgetRequest) { request in
      CopyDiaryView(request: request, calendar: calendar)
    }
    .sheet(item: $repeatedEntry, onDismiss: applyWidgetRequest) { entry in
      if let food = entry.foodItem {
        NavigationStack {
          SavedFoodDetailView(
            food: food, initialQuantity: entry.quantity, mealType: entry.mealType,
            date: selectedDate)
        }
      }
    }
    .cookedBatchQuickLog($batchToLog, onDismiss: applyWidgetRequest)
    .sheet(item: $entryBeingEdited, onDismiss: applyWidgetRequest) { entry in
      EditDiaryEntryView(entry: entry)
    }
  }

  private func refreshDay() {
    let now = Date.now
    selectedDate = DiaryDay.refreshSelection(
      selectedDate, previousNow: referenceDate, now: now, hasOpenEditor: hasOpenEditor,
      calendar: calendar)
    referenceDate = now
  }

  private func applyWidgetRequest() {
    guard canHandleWidgetRequest, let request = widgetRequest else { return }
    // A second Add tap must keep the current search/review and any typed values.
    if mealTypePresentingSheet != nil, request.destination == .addFood {
      widgetRequest = nil
      return
    }
    guard !hasOpenEditor, !showsNutritionDetails, navigationPath.count <= 1 else { return }
    navigationPath = NavigationPath()
    selectedDate = .now
    widgetRequest = nil
    if request.destination == .addFood { mealTypePresentingSheet = .snack }
  }

  private func finishNutritionDetails() {
    if addFoodAfterDetails {
      addFoodAfterDetails = false
      mealTypePresentingSheet = .snack
    }
    applyWidgetRequest()
  }

  private var copyDayButton: some View {
    Button {
      copyRequest = DiaryCopyRequest(date: selectedDate, meal: nil)
    } label: {
      Label("Copy a Day", systemImage: "doc.on.doc")
        .heliosFont(.callout)
        .foregroundStyle(theme.palette.text.primary.color)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("diaryCopyDay")
  }

  @ViewBuilder private var copyToTodayButton: some View {
    if !selectedDayEntries.isEmpty,
      calendar.startOfDay(for: selectedDate) < calendar.startOfDay(for: referenceDate)
    {
      Button {
        copyRequest = DiaryCopyRequest(date: .now, meal: nil, sourceDate: selectedDate)
      } label: {
        Label("Copy to Today", systemImage: "calendar.badge.plus")
          .heliosFont(.callout)
          .foregroundStyle(theme.palette.text.primary.color)
          .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("diaryCopyToToday")
    }
  }

  @ViewBuilder private var diaryReviewControl: some View {
    if !selectedDayEntries.isEmpty,
      calendar.startOfDay(for: selectedDate) <= calendar.startOfDay(for: referenceDate)
    {
      Menu {
        Button("Finished logging", systemImage: "checkmark.circle") { markDiaryDay(.finished) }
          .accessibilityIdentifier("diaryReviewFinished")
        Button("Partial", systemImage: "circle.lefthalf.filled") { markDiaryDay(.partial) }
          .accessibilityIdentifier("diaryReviewPartial")
        Button("Clear mark", systemImage: "arrow.uturn.backward") { markDiaryDay(nil) }
          .disabled(runtime.diaryReview(on: selectedDate, calendar: calendar) == nil)
          .accessibilityIdentifier("diaryReviewClear")
      } label: {
        Label {
          VStack(alignment: .leading, spacing: 3) {
            Text("Day review").heliosFont(.callout)
            Text(diaryReviewStatus).heliosFont(.caption)
              .foregroundStyle(theme.palette.text.secondary.color)
          }
          .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "checklist")
        }
        .foregroundStyle(theme.palette.text.primary.color)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .contentShape(Rectangle())
      }
      .accessibilityIdentifier("diaryDayReview")
    }
  }

  private var diaryReviewStatus: LocalizedStringKey {
    switch runtime.diaryReview(on: selectedDate, calendar: calendar) {
    case .finished: "Finished logging"
    case .partial: "Partial"
    case nil: "Unreviewed"
    }
  }

  private func markDiaryDay(_ review: DiaryDayReview?) {
    runtime.setDiaryReview(review, on: selectedDate, calendar: calendar)
  }

  private var dateControls: some View {
    DatePicker("Diary date", selection: $selectedDate, displayedComponents: .date)
      .datePickerStyle(.compact)
      // Keep the date picker and diary filtering in the same local calendar day.
      .environment(\.timeZone, calendar.timeZone)
      .frame(minHeight: 48)
      .accessibilityIdentifier("diaryDate")
  }

  private func showNutrition(_ metric: DiarySummaryMetric) {
    selectedMetric = metric
    showsNutritionDetails = true
  }

  private var daySummary: some View {
    let totals = dailyTotals
    let macros: [DiarySummaryMetric] = [.protein, .carbs, .fat]
    return VStack(alignment: .leading, spacing: HeliosTokens.space(2)) {
      HStack(spacing: 12) {
        Button {
          showNutrition(.calories)
        } label: {
          MacroRings(
            rings: macros.map { metric in
              let progress =
                DiaryNutritionMetric(
                  value: metric.value(in: totals), goal: metric.goal(in: profiles.first)
                ).progress ?? 0
              return (progress, metric.color(in: theme))
            }, lineWidth: 4, gap: 2
          ) {
            Image(systemName: "ellipsis").font(.caption2)
              .foregroundStyle(theme.palette.text.secondary.color)
          }
          .frame(width: 52, height: 52)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Nutrition details")
        .accessibilityHint("Opens Macro Mix Score and swipeable nutrition details")
        .accessibilityIdentifier("diaryNutritionDetails")

        Text(energy.sentence(totals.calories))
          .heliosFont(.section)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityLabel(energy.spoken(totals.calories))
          .accessibilityIdentifier("diaryCalories")
      }
      if typeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 0) {
          ForEach(macros) { metric in macroButton(metric, totals: totals) }
        }
      } else {
        ViewThatFits(in: .horizontal) {
          HStack(alignment: .top, spacing: HeliosTokens.space(2)) {
            ForEach(macros) { metric in macroButton(metric, totals: totals, inline: true) }
          }
          VStack(alignment: .leading, spacing: 0) {
            ForEach(macros) { metric in macroButton(metric, totals: totals) }
          }
        }
      }
    }
    .padding(.vertical, HeliosTokens.space(3))
  }

  private func macroButton(
    _ metric: DiarySummaryMetric, totals: MacroTotals, inline: Bool = false
  ) -> some View {
    let value = NutritionInput.format(metric.value(in: totals), locale: locale)
    return Button {
      showNutrition(metric)
    } label: {
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 5) {
          Circle().fill(metric.color(in: theme)).frame(width: 8, height: 8)
            .accessibilityHidden(true)
          Text(metric.title)
            .heliosFont(.caption)
            .foregroundStyle(theme.palette.text.secondary.color)
        }
        Text("\(value) g").heliosFont(.bodyStrong)
      }
      .fixedSize(horizontal: inline, vertical: true)
      .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel("\(value) \(metric.accessibilityUnit(energy))")
    .accessibilityHint("Opens nutrition details")
    .accessibilityIdentifier("diaryOverview-\(metric.rawValue)")
  }

  private var nutritionDetails: some View {
    NavigationStack {
      ScrollViewReader { scroll in
        ScrollView {
          VStack(spacing: HeliosTokens.space(4)) {
            detailDayControls
            MacroMixCard(
              totals: dailyTotals, profile: profiles.first, hasEntries: !selectedDayEntries.isEmpty,
              isToday: calendar.isDate(selectedDate, inSameDayAs: referenceDate)
            ) { nutrient in
              switch nutrient {
              case .protein: selectedMetric = .protein
              case .carbs: selectedMetric = .carbs
              case .fat: selectedMetric = .fat
              }
              scroll.scrollTo("diary-nutrition-pages", anchor: .top)
            }
            .glassCard()

            Button {
              addFoodAfterDetails = true
              showsNutritionDetails = false
            } label: {
              Label("Add food", systemImage: "plus")
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.heliosPrimary)
            .accessibilityIdentifier("diaryAddFood")

            MacroTotalsSummaryView(
              totals: dailyTotals, profile: profiles.first, date: selectedDate, energy: energy,
              selectedMetric: $selectedMetric
            )
            .glassCard()
            .id("diary-nutrition-pages")
          }
          .padding(HeliosTokens.space(4))
        }
      }
      .caliberScreen()
      .navigationTitle("Nutrition details")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { showsNutritionDetails = false }
            .accessibilityIdentifier("diaryNutritionDetailsDone")
        }
      }
    }
    .profileAvatar()
    .defersExternalWidgetNavigation()
  }

  @ViewBuilder private var detailDayControls: some View {
    if typeSize.isAccessibilitySize {
      VStack(alignment: .leading, spacing: 4) {
        dateControls
        HStack {
          dayButton(offset: -1)
          Spacer()
          dayButton(offset: 1)
        }
      }
    } else {
      HStack {
        dayButton(offset: -1)
        dateControls
        dayButton(offset: 1)
      }
    }
  }

  /// Display only: stored values stay in kcal.
  private var energy: CaliberEnergyDisplay {
    CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale)
  }

  private func dayButton(offset: Int) -> some View {
    Button {
      // Calendar-day movement preserves the local day across daylight-saving changes.
      if let date = calendar.date(byAdding: .day, value: offset, to: selectedDate) {
        selectedDate = date
      }
    } label: {
      Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
        .frame(minWidth: 48, minHeight: 48)
    }
    .buttonStyle(.borderless)
    .accessibilityLabel(offset < 0 ? "Previous diary day" : "Next diary day")
    .accessibilityIdentifier(offset < 0 ? "diaryPreviousDay" : "diaryNextDay")
  }

  private func delete(entries: [DiaryEntry], at offsets: IndexSet) {
    for index in offsets {
      modelContext.delete(entries[index])
    }
  }

  // Built in its own function: inline, Xcode 16.4 cannot type-check this list and
  // reports a misleading ChartContentBuilder error (D108).
  @ViewBuilder private func mealSection(_ meal: MealType) -> some View {
    let entries = selectedDayEntries.filter { $0.mealType == meal }
    Section {
      if entries.isEmpty {
        Text("No items yet")
          .foregroundStyle(theme.palette.text.secondary.color)
      } else {
        if expandedMealMacros.contains(meal) {
          mealMacros(entries: entries)
        }
        ForEach(entries) { entry in
          Button {
            entryBeingEdited = entry
          } label: {
            DiaryEntryRow(entry: entry, energy: energy)
              .foregroundStyle(.primary)
              .frame(maxWidth: .infinity, alignment: .leading)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityHint("Edit this diary entry")
          .accessibilityIdentifier("diaryEntry-\(entry.id.uuidString)")
          .contextMenu {
            if entry.foodItem != nil {
              Button("Log Again") { repeatedEntry = entry }
              Button("Repeat This Meal") {
                copyRequest = DiaryCopyRequest(
                  date: selectedDate, meal: entry.mealType, sourceDate: selectedDate)
              }

            }
          }
        }
        .onDelete { offsets in
          delete(entries: entries, at: offsets)
        }
      }
    } header: {
      if typeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: HeliosTokens.space(1)) {
          mealHeading(meal, entries: entries)
          HStack {
            mealActionButton(meal, copy: true)
            mealActionButton(meal, copy: false)
          }
        }
        .textCase(nil)
      } else {
        HStack(spacing: HeliosTokens.space(2)) {
          mealHeading(meal, entries: entries)
            .frame(maxWidth: .infinity, alignment: .leading)
          mealActionButton(meal, copy: true)
          mealActionButton(meal, copy: false)
        }
        .textCase(nil)
      }
    }
  }

  private func mealMacros(entries: [DiaryEntry]) -> some View {
    let grams = MacroGrams(totals: MacroCalculator.totals(for: entries))
    return VStack(alignment: .leading, spacing: 4) {
      ForEach(MacroNutrient.allCases, id: \.self) { nutrient in
        let value = grams[nutrient].formatted(
          .number.precision(.fractionLength(0...1)).locale(locale))
        Text("\(nutrient.title) · \(value) g")
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Meal macro totals")
  }

  @ViewBuilder private func mealHeading(_ meal: MealType, entries: [DiaryEntry]) -> some View {
    let totals = MacroCalculator.totals(for: entries)
    let expanded = expandedMealMacros.contains(meal)
    let heading = VStack(alignment: .leading, spacing: 1) {
      Text(meal.displayName).heliosFont(.bodyStrong)
      Text(energy.short(totals.calories))
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
    }
    .foregroundStyle(theme.palette.text.primary.color)
    .fixedSize(horizontal: false, vertical: true)
    .frame(minHeight: 48, alignment: .leading)
    .accessibilityAddTraits(.isHeader)

    if entries.isEmpty {
      heading
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("diaryMealHeader-\(meal.rawValue)")
    } else {
      Button {
        if expanded { expandedMealMacros.remove(meal) } else { expandedMealMacros.insert(meal) }
      } label: {
        heading.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(.isHeader)
      .accessibilityValue(expanded ? "Macros expanded" : "Macros collapsed")
      .accessibilityHint(expanded ? "Hides meal macros" : "Shows meal macros")
      .accessibilityIdentifier("diaryMealHeader-\(meal.rawValue)")
    }
  }

  private func mealActionButton(_ meal: MealType, copy: Bool) -> some View {
    return Button {
      if copy {
        copyRequest = DiaryCopyRequest(date: selectedDate, meal: meal)
      } else {
        mealTypePresentingSheet = meal
      }
    } label: {
      Image(systemName: copy ? "doc.on.doc" : "plus.circle")
        .heliosFont(.body)
        .foregroundStyle(theme.palette.text.primary.color)
        .frame(width: 48, height: 48)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(copy ? "Copy \(meal.displayName)" : "Add to \(meal.displayName)")
    .accessibilityIdentifier(
      copy ? "diaryCopy-\(meal.rawValue)" : "diaryAdd-\(meal.rawValue)")
  }

}

private struct DiaryEntryRow: View {
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.heliosTheme) private var theme
  let entry: DiaryEntry
  let energy: CaliberEnergyDisplay

  var body: some View {
    Group {
      if typeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 8) {
          description
          amount
        }
      } else {
        HStack(alignment: .top, spacing: 16) {
          description.frame(maxWidth: .infinity, alignment: .leading)
          amount
        }
      }
    }
    .padding(.vertical, 6)
    .frame(minHeight: 48)
    .accessibilityElement(children: .combine)
  }

  private var description: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(entry.foodItem?.name ?? "Unknown food")
        .heliosFont(.bodyStrong)
        .fixedSize(horizontal: false, vertical: true)
      Text(
        "\(NutritionInput.format(entry.quantity, locale: locale)) × \(entry.foodItem?.servingDescription ?? "serving")"
      )
      .heliosFont(.caption)
      .foregroundStyle(theme.palette.text.secondary.color)
      Text(
        "P \(NutritionInput.format(entry.protein, locale: locale)) g · C \(NutritionInput.format(entry.carbs, locale: locale)) g · F \(NutritionInput.format(entry.fat, locale: locale)) g"
      )
      .heliosFont(.caption)
      .foregroundStyle(theme.palette.text.secondary.color)
      .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var amount: some View {
    VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
      Text(energy.number(entry.calories)).heliosFont(.metricValue)
      Text(energy.symbol).heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
    }
  }
}

/// A new presentation of the existing stored totals. This never changes a saved
/// goal or replaces reported calories with a 4/4/9 macro estimate.
private struct MacroTotalsSummaryView: View {
  @EnvironmentObject private var healthEnergy: HealthEnergyModel
  @State private var goalTime = Date.now
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.caliberProfileAction) private var openProfile
  let totals: MacroTotals
  let profile: UserProfile?
  let date: Date
  let energy: CaliberEnergyDisplay

  @Binding var selectedMetric: DiarySummaryMetric

  private var selectedNutrition: DiaryNutritionMetric {
    let base = selectedMetric.goal(in: profile)
    let now = max(goalTime, Date.now)
    let goal: Double?
    if selectedMetric == .calories, Calendar.current.isDate(date, inSameDayAs: now), let base {
      goal = healthEnergy.goal(base: base, at: now)?.total
    } else {
      goal = base
    }
    return DiaryNutritionMetric(value: selectedMetric.value(in: totals), goal: goal)
  }

  var body: some View {
    VStack(spacing: 16) {
      metricPanel
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { goalTime = $0 }
        .contentShape(Rectangle())
        .simultaneousGesture(metricSwipe)

      metricPicker

      HStack(spacing: 12) {
        pageButton(step: -1, label: "Previous nutrition metric", symbol: "chevron.left")
        Text(
          "\(selectedMetric.accessibilityName) · \(selectedMetric.index + 1) of \(DiarySummaryMetric.allCases.count)"
        )
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
        pageButton(step: 1, label: "Next nutrition metric", symbol: "chevron.right")
      }

      Text("Swipe or choose a metric")
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
        .accessibilityHidden(true)
    }
    .padding(.vertical, 12)
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Daily nutrition summary")
    .accessibilityValue(
      "\(selectedMetric.accessibilityName), page \(selectedMetric.index + 1) of \(DiarySummaryMetric.allCases.count)"
    )
    .accessibilityAdjustableAction { direction in
      switch direction {
      case .increment: selectMetric(step: 1)
      case .decrement: selectMetric(step: -1)
      @unknown default: break
      }
    }
    .accessibilityAction(named: Text("Next nutrition metric")) { selectMetric(step: 1) }
    .accessibilityAction(named: Text("Previous nutrition metric")) { selectMetric(step: -1) }
  }

  private var metricPanel: some View {
    VStack(spacing: 10) {
      Text(selectedMetric.title)
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)

      if selectedNutrition.goal != nil && !typeSize.isAccessibilitySize {
        figure
          .padding(24)
          .frame(maxWidth: .infinity, minHeight: 210)
          .background {
            Circle().stroke(theme.palette.border.hairline.color, lineWidth: 4)
              .overlay {
                Circle().trim(from: 0, to: selectedNutrition.progress ?? 0)
                  .stroke(
                    selectedMetric.color(in: theme),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                  )
                  .rotationEffect(.degrees(-90))
              }
              .frame(width: 210, height: 210)
              .accessibilityHidden(true)
          }
      } else {
        // At AX sizes the value gets the full card width without a decorative ring.
        figure.frame(maxWidth: .infinity, minHeight: typeSize.isAccessibilitySize ? nil : 210)
      }

      goalSummary
      if selectedMetric == .calories,
        Calendar.current.isDate(date, inSameDayAs: max(goalTime, Date.now)),
        let profile
      {
        HealthEnergyGoalBreakdown(base: profile.dailyCalorieGoal)
      }
      Text("Food totals · activity is shown separately")
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
        .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity)
  }

  private var goalSummary: some View {
    Group {
      if selectedNutrition.value == nil {
        Text("Review the logged nutrition values")
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      } else if let over = selectedNutrition.aboveGoal, over > 0 {
        balanceText(over, suffix: selectedMetric.aboveGoalLabel(energy), isAboveGoal: true)
      } else if let left = selectedNutrition.remaining {
        balanceText(left, suffix: selectedMetric.remainingLabel(energy))
      } else if let openProfile {
        Button("Set goals in Profile", action: openProfile)
          .buttonStyle(.heliosSecondary)
          .frame(minHeight: 48)
          .accessibilityIdentifier("diarySetGoals")
      } else {
        Text("No daily goal set")
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
  }

  @ViewBuilder private var metricPicker: some View {
    if typeSize.isAccessibilitySize {
      VStack(spacing: 8) {
        ForEach(DiarySummaryMetric.allCases) { metric in metricButton(metric) }
      }
    } else {
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 6) {
          ForEach(DiarySummaryMetric.allCases) { metric in metricButton(metric, inline: true) }
        }
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
          ForEach(DiarySummaryMetric.allCases) { metric in metricButton(metric) }
        }
      }
    }
  }

  private func metricButton(_ metric: DiarySummaryMetric, inline: Bool = false) -> some View {
    let selected = selectedMetric == metric
    let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
    return Button {
      // The button is also the non-swipe alternative to changing card pages.
      selectedMetric = metric
    } label: {
      Text(metric.title)
        .heliosFont(selected ? .bodyStrong : .footnote)
        .foregroundStyle(
          selected ? theme.palette.text.primary.color : theme.palette.text.secondary.color
        )
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: inline, vertical: true)
        .frame(minWidth: 48, maxWidth: .infinity, minHeight: 48)
        .background {
          shape.fill(
            selected ? theme.palette.accent.subtle.color : theme.palette.glass.raised.color)
        }
        .overlay {
          shape.strokeBorder(
            selected ? theme.palette.accent.base.color : theme.palette.border.hairline.color,
            lineWidth: selected ? 1.5 : 1)
        }
        .contentShape(shape)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Show \(metric.accessibilityName)")
    .accessibilityValue(selected ? "Selected" : "")
    .accessibilityAddTraits(selected ? .isSelected : [])
    .accessibilityIdentifier("diaryMetric-\(metric.rawValue)")
  }

  private func pageButton(step: Int, label: String, symbol: String) -> some View {
    Button {
      selectMetric(step: step)
    } label: {
      Image(systemName: symbol)
        .frame(minWidth: 48, minHeight: 48)
        .background(theme.palette.glass.raised.color, in: Circle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityIdentifier(step < 0 ? "diaryPreviousMetric" : "diaryNextMetric")
  }

  private var metricSwipe: some Gesture {
    DragGesture(minimumDistance: 28)
      .onEnded { gesture in
        let horizontal = gesture.translation.width
        let vertical = gesture.translation.height
        guard abs(horizontal) >= 44, abs(horizontal) > abs(vertical) * 1.25 else { return }
        // There is no sliding animation, so the page also respects Reduce Motion.
        selectMetric(step: horizontal < 0 ? 1 : -1)
      }
  }

  private func selectMetric(step: Int) {
    let count = DiarySummaryMetric.allCases.count
    let next = (selectedMetric.index + step + count) % count
    selectedMetric = DiarySummaryMetric.allCases[next]
  }

  private var figure: some View {
    VStack(spacing: 4) {
      Text(selectedNutrition.value.map { display($0) } ?? "—")
        .heliosFont(.hero)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityLabel(
          selectedNutrition.value.map {
            "\(display($0)) \(selectedMetric.accessibilityUnit(energy))"
          } ?? "\(selectedMetric.accessibilityName) unavailable"
        )
        .accessibilityIdentifier("diaryMetricValue-\(selectedMetric.rawValue)")
      if let goal = selectedNutrition.goal {
        Text(
          "of \(display(goal)) \(selectedMetric.visibleUnit(energy))"
        )
        .heliosFont(.footnote)
        .multilineTextAlignment(.center)
        .foregroundStyle(theme.palette.text.secondary.color)
      } else {
        Text(LocalizedStringKey("\(selectedMetric.accessibilityName) logged · no goal set"))
          .heliosFont(.footnote)
          .multilineTextAlignment(.center)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
  }

  /// Canonical kcal and grams in, display text out. Energy converts here only; the ring,
  /// remaining and above-goal arithmetic above all stay in stored kcal.
  private func display(_ value: Double) -> String {
    selectedMetric == .calories
      ? energy.number(value) : NutritionInput.format(value, locale: locale)
  }

  private func balanceText(
    _ value: Double, suffix: LocalizedStringKey, isAboveGoal: Bool = false
  ) -> some View {
    VStack(spacing: 2) {
      Text(
        isAboveGoal && selectedMetric == .calories ? energy.aboveGoalNumber(value) : display(value)
      )
      .heliosFont(.bodyStrong)
      Text(suffix)
        .heliosFont(.caption)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity)
    .padding(8)
    .background(theme.palette.accent.subtle.color, in: RoundedRectangle(cornerRadius: 14))
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("diaryEnergyBalance")
  }
}

enum DiarySummaryMetric: String, CaseIterable, Identifiable {
  case calories
  case protein
  case carbs
  case fat

  var id: String { rawValue }
  var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
  var title: LocalizedStringKey { LocalizedStringKey(accessibilityName) }
  var accessibilityName: String { rawValue.capitalized }
  /// The unit after a figure in a sentence ("of 2350 calories", "of 9,832.4 kJ").
  func visibleUnit(_ energy: CaliberEnergyDisplay) -> String {
    self == .calories ? energy.sentenceUnit : accessibilityUnit(energy)
  }
  func accessibilityUnit(_ energy: CaliberEnergyDisplay) -> String {
    switch self {
    case .calories: energy.spokenUnit
    case .protein: "grams protein"
    case .carbs: "grams carbohydrates"
    case .fat: "grams fat"
    }
  }
  func remainingLabel(_ energy: CaliberEnergyDisplay) -> LocalizedStringKey {
    switch self {
    case .calories:
      energy.unit == .kilocalories ? "calories remaining" : "kJ remaining"
    case .protein: "grams protein remaining"
    case .carbs: "grams carbohydrates remaining"
    case .fat: "grams fat remaining"
    }
  }
  func aboveGoalLabel(_ energy: CaliberEnergyDisplay) -> LocalizedStringKey {
    switch self {
    case .calories:
      energy.unit == .kilocalories ? "calories above goal" : "kJ above goal"
    case .protein: "grams protein above goal"
    case .carbs: "grams carbohydrates above goal"
    case .fat: "grams fat above goal"
    }
  }

  func value(in totals: MacroTotals) -> Double {
    switch self {
    case .calories: totals.calories
    case .protein: totals.protein
    case .carbs: totals.carbs
    case .fat: totals.fat
    }
  }

  func goal(in profile: UserProfile?) -> Double? {
    switch self {
    case .calories: profile?.dailyCalorieGoal
    case .protein: profile?.proteinGoal
    case .carbs: profile?.carbGoal
    case .fat: profile?.fatGoal
    }
  }

  func color(in theme: HeliosTheme) -> Color {
    switch self {
    case .calories: theme.palette.data.energy.color
    case .protein: theme.palette.data.protein.color
    case .carbs: theme.palette.data.carbs.color
    case .fat: theme.palette.data.fat.color
    }
  }
}

#Preview {
  let runtime = FoundationRuntime(previewing: true)
  DiaryView()
    .modelContainer(
      for: [
        FoodItem.self, DiaryEntry.self, UserProfile.self, TrainingWorkout.self,
        TrainingDayPlan.self, NutritionGoalSetup.self,
      ], inMemory: true
    )
    .environmentObject(runtime)
    .environmentObject(runtime.healthEnergy)
}
