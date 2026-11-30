import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

struct DinnerSwapButton: View {
  @Environment(\.calendar) private var calendar
  @Query private var plans: [DinnerSwapPlan]
  @State private var showing = false
  let date: Date
  let entries: [DiaryEntry]

  private var plan: DinnerSwapPlan? {
    let key = TrainingDayPlan.dayKey(for: date, calendar: calendar)
    return plans.first { $0.dayKey == key }
  }

  var body: some View {
    Button {
      showing = true
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Label("Dinner Swap", systemImage: "arrow.left.arrow.right")
          .heliosFont(.bodyStrong)
        if let plan, let selection = plan.selection {
          let logged = entries.contains { $0.id == plan.confirmedEntryID }
          Text(logged ? "Logged · \(selection.name)" : "Planned · \(selection.name)")
            .heliosFont(.footnote)
            .foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
      .padding(.horizontal, 16)
      .background { GlassBackground(level: .base, cornerRadius: 16) }
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("openDinnerSwap")
    .sheet(isPresented: $showing) {
      DinnerSwapView(date: date, initial: plan?.selection)
        .defersExternalWidgetNavigation()
    }
  }
}

private struct DinnerSwapView: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.dismiss) private var dismiss
  @Environment(\.locale) private var locale
  @Environment(\.modelContext) private var context
  @Environment(\.dynamicTypeSize) private var typeSize
  @EnvironmentObject private var runtime: FoundationRuntime
  @EnvironmentObject private var healthEnergy: HealthEnergyModel
  @Query private var plans: [DinnerSwapPlan]
  @Query private var entries: [DiaryEntry]
  @Query private var profiles: [UserProfile]
  @Query(sort: \SavedMeal.name) private var meals: [SavedMeal]
  @Query(sort: \SavedRestaurantOrder.name) private var orders: [SavedRestaurantOrder]
  @Query private var templates: [BuildableItemTemplate]
  @State private var planned: Draft
  @State private var alternative = Draft()
  @State private var message: String?
  @State private var preparedLocale = false
  @FocusState private var focusedPortion: String?
  let date: Date

  init(date: Date, initial: DinnerSnapshot?) {
    self.date = date
    _planned = State(initialValue: Draft(choice: initial?.choice))
  }

  private var plan: DinnerSwapPlan? {
    let key = TrainingDayPlan.dayKey(for: date, calendar: calendar)
    return plans.first { $0.dayKey == key }
  }

  private var confirmed: DiaryEntry? {
    guard let id = plan?.confirmedEntryID else { return nil }
    return entries.first { $0.id == id }
  }

  var body: some View {
    NavigationStack {
      Form {
        if let confirmed {
          Section("Dinner logged") {
            Text(confirmed.foodItem?.name ?? "Dinner")
              .accessibilityIdentifier("dinnerSwapLogged")
            Text("Open the diary to edit this dinner.")
              .foregroundStyle(.secondary)
          }
        } else if meals.isEmpty && orders.isEmpty {
          ContentUnavailableView {
            Label("No saved meals or orders", systemImage: "fork.knife")
          } description: {
            Text("Save a recipe or restaurant order in My Meals to compare it here.")
          }
        } else {
          let first = resolve(planned)
          let second = resolve(alternative)
          candidateSection("Planned dinner", prefix: "planned", draft: $planned, result: first)
          candidateSection(
            "Alternative", prefix: "alternative", draft: $alternative, result: second)
          if first?.value != nil || second?.value != nil {
            if !runtime.settings.hideNumbers {
              comparison(planned: first?.value, alternative: second?.value)
            }
            actions(planned: first?.value, alternative: second?.value)
          }
          if plan?.selection != nil {
            Section {
              Button("Clear Dinner Plan", role: .destructive, action: clearPlan)
                .frame(minHeight: 48)
            }
          }
        }
        if let message {
          Section {
            Text(message)
              .accessibilityIdentifier("dinnerSwapMessage")
          }
        }
      }
      .caliberScreen()
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle("Dinner Swap")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
        ToolbarItem(placement: .keyboard) {
          Button("Done") { focusedPortion = nil }
            .accessibilityIdentifier("dinnerSwapKeyboardDone")
        }
      }
    }
    .onAppear {
      guard !preparedLocale else { return }
      planned.amount = NutritionInput.reformatted(planned.amount, from: .current, to: locale)
      preparedLocale = true
    }
  }

  private var energy: CaliberEnergyDisplay {
    CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale)
  }

  private func resolve(_ draft: Draft) -> Result<DinnerSnapshot, Error>? {
    guard let source = draft.source else { return nil }
    return Result {
      guard let amount = NutritionInput.quantity(draft.amount, locale: locale) else {
        throw DinnerSwapEditor.Issue.invalidPortion
      }
      return try DinnerSwapEditor.resolve(
        DinnerChoice(source: source, amount: amount, recipeUnit: draft.unit),
        meals: meals, orders: orders, templates: templates, locale: locale)
    }
  }

  @ViewBuilder private func candidateSection(
    _ title: LocalizedStringKey, prefix: String, draft: Binding<Draft>,
    result: Result<DinnerSnapshot, Error>?
  ) -> some View {
    Section(title) {
      // Missing saved sources remain visible as a draft that can be replaced.
      Picker("Saved meal or order", selection: sourceSelection(for: draft)) {
        Text("Choose").tag(Optional<DinnerSource>.none)
        ForEach(meals) { meal in
          Text(meal.name).tag(Optional(DinnerSource.recipe(meal.id)))
        }
        ForEach(orders) { order in
          Text(order.name).tag(Optional(DinnerSource.restaurantOrder(order.id)))
        }
        if let source = draft.source.wrappedValue, !isAvailable(source) {
          Text("Saved option unavailable").tag(Optional(source))
        }
      }
      .pickerStyle(.menu)
      .accessibilityIdentifier("dinnerSwapSource-\(prefix)")
      if let source = draft.source.wrappedValue, isAvailable(source) {
        if case .recipe(let id) = source {
          let supportsGrams = meals.first { $0.id == id }?.cookedYieldGrams != nil
          if supportsGrams || draft.unit.wrappedValue == .cookedGrams {
            Picker("Portion unit", selection: draft.unit) {
              ForEach(RecipePortionUnit.allCases) { unit in
                Text(unit.displayName).tag(unit)
              }
            }
          }
        }
        VStack(alignment: .leading, spacing: 4) {
          Text("Portion").heliosFont(.caption).foregroundStyle(.secondary)
          TextField("Portion", text: draft.amount)
            .keyboardType(.decimalPad)
            .focused($focusedPortion, equals: prefix)
            .frame(minHeight: 44)
            .accessibilityIdentifier("dinnerSwapPortion-\(prefix)")
        }
      }

      switch result {
      case .success(let snapshot):
        Text(snapshot.servingDescription).heliosFont(.footnote).foregroundStyle(.secondary)
      case .failure(let error):
        Text(error.localizedDescription)
          .foregroundStyle(.secondary)
          .accessibilityIdentifier("dinnerSwapIssue-\(prefix)")
        if case .restaurantOrder(let id)? = draft.source.wrappedValue,
          let order = orders.first(where: { $0.id == id }),
          let template = templates.first(where: { $0.id == order.templateID })
        {
          NavigationLink("Review Saved Order") {
            BuildYourOwnView(template: template, mealType: .dinner, date: date, restoring: order)
          }
        }
      case nil: EmptyView()
      }
    }
  }

  private func sourceSelection(for draft: Binding<Draft>) -> Binding<DinnerSource?> {
    Binding(
      get: { draft.source.wrappedValue },
      set: { source in
        draft.wrappedValue = Draft(source: source)
        if case .restaurantOrder(let id)? = source,
          let order = orders.first(where: { $0.id == id })
        {
          draft.amount.wrappedValue = NutritionInput.format(order.quantity, locale: locale)
        }
        message = nil
      })
  }

  @ViewBuilder private func actions(planned: DinnerSnapshot?, alternative: DinnerSnapshot?)
    -> some View
  {
    if let planned { choiceActions(planned, role: "planned", isAlternative: false) }
    if let alternative { choiceActions(alternative, role: "alternative", isAlternative: true) }
  }

  private func choiceActions(
    _ snapshot: DinnerSnapshot, role: String, isAlternative: Bool
  ) -> some View {
    Section {
      Button("Use as Dinner Plan") { save(snapshot, log: false, isAlternative: isAlternative) }
        .frame(minHeight: 48)
        .accessibilityIdentifier("dinnerSwapPlan-\(role)")
      Button("Log This Dinner") { save(snapshot, log: true, isAlternative: isAlternative) }
        .frame(minHeight: 48)
        .accessibilityIdentifier("dinnerSwapLog-\(role)")
    } header: {
      Text(snapshot.name)
    }
  }

  private func isAvailable(_ source: DinnerSource) -> Bool {
    switch source {
    case .recipe(let id): meals.contains { $0.id == id }
    case .restaurantOrder(let id): orders.contains { $0.id == id }
    }
  }

  private func comparison(planned: DinnerSnapshot?, alternative: DinnerSnapshot?) -> some View {
    let logged = MacroCalculator.totals(
      for: entries.filter { calendar.isDate($0.date, inSameDayAs: date) })
    let profile = profiles.first
    let layout =
      typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    return Section {
      ForEach(DiarySummaryMetric.allCases) { metric in
        let goal = goal(for: metric, profile: profile)
        VStack(alignment: .leading, spacing: 4) {
          Text(metric.title).heliosFont(.bodyStrong)
          layout {
            if let planned {
              comparisonValue(
                "Planned", metric: metric, portion: planned, logged: logged, goal: goal)
            }
            if let alternative {
              comparisonValue(
                "Alternative", metric: metric, portion: alternative, logged: logged, goal: goal)
            }
          }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("dinnerSwapComparison-\(metric.rawValue)")
      }
    } header: {
      Text("After Dinner")
    } footer: {
      Text("Each option starts with the same foods already logged for this date.")
    }
  }

  private func comparisonValue(
    _ label: LocalizedStringKey, metric: DiarySummaryMetric, portion: DinnerSnapshot,
    logged: MacroTotals, goal: Double?
  ) -> some View {
    let after = DiaryNutritionMetric(
      value: metric.value(in: logged) + metric.value(in: portion.totals), goal: goal)
    return VStack(alignment: .leading, spacing: 2) {
      Text(label).foregroundStyle(.secondary)
      if let above = after.aboveGoal, above > 0 {
        Text("\(amount(above, for: metric)) above goal")
      } else if let remaining = after.remaining {
        Text("\(amount(remaining, for: metric)) left")
      } else if let total = after.value {
        Text("\(amount(total, for: metric)) total")
      } else {
        Text("Amount unavailable")
      }
    }
    .heliosFont(.footnote)
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func goal(for metric: DiarySummaryMetric, profile: UserProfile?) -> Double? {
    guard let base = metric.goal(in: profile) else { return nil }
    if metric == .calories, calendar.isDateInToday(date) {
      return healthEnergy.goal(base: base)?.total
    }
    return base
  }

  private func amount(_ value: Double, for metric: DiarySummaryMetric) -> String {
    let shown = metric == .calories ? UnitFormatting.energy(value, unit: energy.unit) : value
    let unit = metric == .calories ? energy.symbol : "g"
    let digits = UnitFormatting.number(shown > 0 && shown < 0.05 ? 0.1 : shown, locale: locale)
    return "\(shown > 0 && shown < 0.05 ? "<" : "")\(digits) \(unit)"
  }

  private func save(_ snapshot: DinnerSnapshot, log: Bool, isAlternative: Bool) {
    guard calendar.isDateInToday(date) else {
      message = "The date changed. Open Dinner Swap again from Today."
      return
    }
    do {
      try DinnerSwapEditor.save(
        snapshot, date: date, calendar: calendar, locale: locale, logDinner: log, in: context)
      if log {
        message = nil
      } else {
        if isAlternative {
          let previous = planned
          planned = Draft(choice: snapshot.choice, locale: locale)
          alternative = previous
        }
        message = "Dinner plan saved."
      }
    } catch {
      message = error.localizedDescription
    }
  }

  private func clearPlan() {
    guard let plan else { return }
    do {
      try DinnerSwapEditor.clear(plan, in: context)
      planned = Draft()
      message = "Dinner plan cleared."
    } catch {
      message = error.localizedDescription
    }
  }

  private struct Draft: Equatable {
    var source: DinnerSource?
    var amount = "1"
    var unit = RecipePortionUnit.servings

    init(source: DinnerSource? = nil) { self.source = source }

    init(choice: DinnerChoice?, locale: Locale = .current) {
      source = choice?.source
      amount = choice.map { NutritionInput.format($0.amount, locale: locale) } ?? "1"
      unit = choice?.recipeUnit ?? .servings
    }
  }
}

extension Result {
  fileprivate var value: Success? { try? get() }
}
