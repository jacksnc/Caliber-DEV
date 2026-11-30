import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

/// Today lets the user pin a reusable plan. Diary shows the copy for the selected date.
struct TrainingDayPlanCard: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.locale) private var locale
  @EnvironmentObject private var runtime: FoundationRuntime
  @Query private var plans: [TrainingDayPlan]
  @Query private var profiles: [UserProfile]
  @Query(sort: \NutritionGoalSetup.updatedAt, order: .reverse) private var setups:
    [NutritionGoalSetup]
  @State private var editingDay: Date?
  let date: Date
  let entries: [DiaryEntry]
  let workouts: [TrainingWorkout]
  var allowsEditing = false

  private var dayPlan: TrainingDayPlan? {
    let key = TrainingDayPlan.dayKey(for: date, calendar: calendar)
    return plans.first { $0.key == key }
  }

  @ViewBuilder var body: some View {
    if !runtime.settings.hideNumbers {
      if allowsEditing || dayPlan != nil {
        content
          .sheet(
            isPresented: Binding(
              get: { editingDay != nil }, set: { if !$0 { editingDay = nil } }
            )
          ) {
            if let editingDay {
              editor(for: editingDay)
                .defersExternalWidgetNavigation()
            }
          }
      }
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let dayPlan, let kind = dayPlan.kind {
        Label(kind.title, systemImage: kind == .lifting ? "dumbbell" : "calendar")
          .heliosFont(.bodyStrong)
          .accessibilityIdentifier("trainingDayPlanKind")
        workoutStatus
        DisclosureGroup("Plan vs. logged") {
          if entries.isEmpty {
            Text("No food logged").heliosFont(.footnote).foregroundStyle(.secondary)
          }
          TrainingPlanNutritionRows(
            targets: dayPlan.targets,
            logged: entries.isEmpty ? nil : MacroCalculator.totals(for: entries),
            energy: CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale))
        }
        .accessibilityIdentifier("trainingDayPlanComparison")
      }
      if allowsEditing {
        Button {
          editingDay = date
        } label: {
          Label(dayPlan == nil ? "Plan Your Day" : "Edit Day Plan", systemImage: "calendar")
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .accessibilityIdentifier("trainingDayPlanEdit")
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var workoutStatus: some View {
    let completed = workouts.contains {
      $0.completedAt != nil && !$0.completedSets.isEmpty
        && calendar.isDate($0.startedAt, inSameDayAs: date)
    }
    return Text(completed ? "Workout logged" : "No workout logged")
      .heliosFont(.footnote)
      .foregroundStyle(.secondary)
      .accessibilityIdentifier("trainingDayPlanWorkoutStatus")
  }

  private func editor(for day: Date) -> some View {
    let profile = profiles.first
    let base = profile.map {
      MacroTotals(
        calories: $0.dailyCalorieGoal, protein: $0.proteinGoal, carbs: $0.carbGoal, fat: $0.fatGoal)
    }
    let coefficient = setups.first { $0.profileID == profile?.id }?.plan?.input.coefficient
    let dayKey = TrainingDayPlan.dayKey(for: day, calendar: calendar)
    let saved = plans.first { $0.key == dayKey }
    return TrainingDayPlanEditorView(
      date: day,
      kind: saved?.kind ?? .lifting,
      lifting: initialTargets(for: .lifting, dayPlan: saved, fallback: base),
      rest: initialTargets(for: .rest, dayPlan: saved, fallback: base),
      coefficient: coefficient ?? .plusFive, locale: locale)
  }

  private func initialTargets(
    for kind: TrainingDayPlan.Kind, dayPlan: TrainingDayPlan?, fallback: MacroTotals?
  ) -> MacroTotals? {
    if let dayPlan, dayPlan.kind == kind { return dayPlan.targets }
    let key = TrainingDayPlan.templateKey(for: kind)
    return plans.first { $0.key == key }?.targets ?? fallback
  }
}

private struct TrainingPlanNutritionRows: View {
  @Environment(\.locale) private var locale
  let targets: MacroTotals
  let logged: MacroTotals?
  let energy: CaliberEnergyDisplay

  var body: some View {
    ForEach(DiarySummaryMetric.allCases) { metric in
      let target = metric.value(in: targets)
      let logged = logged.map { metric.value(in: $0) }
      VStack(alignment: .leading, spacing: 2) {
        Text(metric.title).heliosFont(.bodyStrong)
        Text("Plan \(amount(target, for: metric))")
          .heliosFont(.footnote)
          .accessibilityIdentifier("trainingPlanTarget-\(metric.rawValue)")
        if let logged, logged.isFinite, logged >= 0 {
          Text("Logged \(amount(logged, for: metric))")
            .heliosFont(.footnote)
            .foregroundStyle(.secondary)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
    }
  }

  private func amount(_ value: Double, for metric: DiarySummaryMetric) -> String {
    if metric == .calories {
      return
        "\(UnitFormatting.number(UnitFormatting.energy(value, unit: energy.unit), locale: locale)) \(energy.symbol)"
    }
    return "\(UnitFormatting.number(value, locale: locale)) g"
  }
}

private struct TrainingDayPlanEditorView: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.dismiss) private var dismiss
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var context
  let date: Date
  let coefficient: EnergyEquationCoefficient
  @State private var kind: TrainingDayPlan.Kind
  @State private var lifting: TargetDraft
  @State private var rest: TargetDraft
  @State private var message: String?
  @FocusState private var focusedField: String?

  init(
    date: Date, kind: TrainingDayPlan.Kind, lifting: MacroTotals?, rest: MacroTotals?,
    coefficient: EnergyEquationCoefficient, locale: Locale
  ) {
    self.date = date
    self.coefficient = coefficient
    _kind = State(initialValue: kind)
    _lifting = State(initialValue: TargetDraft(lifting, locale: locale))
    _rest = State(initialValue: TargetDraft(rest, locale: locale))
  }

  private var draft: Binding<TargetDraft> { kind == .lifting ? $lifting : $rest }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          Picker("Day type", selection: $kind) {
            ForEach(TrainingDayPlan.Kind.allCases) { option in
              Text(option.title).tag(option)
            }
          }
          .accessibilityIdentifier("trainingDayPlanPicker")
        } header: {
          Text(date, format: .dateTime.weekday(.wide).month().day())
            .environment(\.timeZone, calendar.timeZone)
        } footer: {
          Text(
            "Your plan is a reference for this date. Your usual goals still apply in Fuel and widgets."
          )
        }
        Section("Your targets") {
          targetField("Energy (kcal)", text: draft.calories, id: "trainingDayPlanCalories")
          targetField("Protein (g)", text: draft.protein, id: "trainingDayPlanProtein")
          targetField("Carbs (g)", text: draft.carbs, id: "trainingDayPlanCarbs")
          targetField("Fat (g)", text: draft.fat, id: "trainingDayPlanFat")
        }
        if let message {
          Text(message).foregroundStyle(.secondary)
            .accessibilityIdentifier("trainingDayPlanError")
        }
        Section {
          Button("Save Day Plan", action: save)
            .frame(minHeight: 48)
            .accessibilityIdentifier("saveTrainingDayPlan")
        }
      }
      .scrollDismissesKeyboard(.interactively)
      .caliberScreen()
      .navigationTitle("Day Plan")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .keyboard) {
          Button("Done") { focusedField = nil }
            .accessibilityIdentifier("trainingDayPlanKeyboardDone")
        }
      }
    }
  }

  private func targetField(_ label: String, text: Binding<String>, id: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(label).heliosFont(.caption).foregroundStyle(.secondary)
        .accessibilityHidden(true)
      TextField(label, text: text, prompt: Text("Enter amount"))
        .keyboardType(.decimalPad)
        .focused($focusedField, equals: id)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
        .frame(minHeight: 44)
    }
  }

  private func save() {
    let values = draft.wrappedValue
    guard
      let targets = NutritionInput.totals(
        calories: values.calories, protein: values.protein, carbs: values.carbs, fat: values.fat,
        locale: locale
      )
    else {
      message = "Enter a valid amount for all four targets."
      return
    }
    guard calendar.isDateInToday(date) else {
      message = "The day changed while this plan was open. Reopen it from Today."
      return
    }
    do {
      try TrainingDayPlanEditor.save(
        kind: kind, targets: targets, date: date, calendar: calendar, coefficient: coefficient,
        in: context)
      dismiss()
    } catch EnergyTargetError.belowCalorieFloor(let floor) {
      message =
        "Enter an energy target of at least \(NutritionInput.format(floor, locale: locale)) kcal."
    } catch {
      message = "Couldn't save your plan. Please try again."
    }
  }

  private struct TargetDraft {
    var calories: String
    var protein: String
    var carbs: String
    var fat: String

    init(_ totals: MacroTotals?, locale: Locale) {
      calories = totals.map { NutritionInput.format($0.calories, locale: locale) } ?? ""
      protein = totals.map { NutritionInput.format($0.protein, locale: locale) } ?? ""
      carbs = totals.map { NutritionInput.format($0.carbs, locale: locale) } ?? ""
      fat = totals.map { NutritionInput.format($0.fat, locale: locale) } ?? ""
    }
  }
}
