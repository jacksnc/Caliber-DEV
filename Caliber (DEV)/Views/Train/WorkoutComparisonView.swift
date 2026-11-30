import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

/// Side-by-side record of one lift on two dates, with the food saved on each date.
/// Descriptive only: it never says a meal caused a change in the sets.
struct WorkoutComparisonView: View {
  let row: TrainingWorkoutExercise
  @Environment(\.modelContext) private var modelContext
  @Environment(\.calendar) private var calendar
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @EnvironmentObject private var runtime: FoundationRuntime
  @State private var earlier: [WorkoutComparisonSession] = []
  @State private var selectedID: UUID?
  @State private var food: [Date: WorkoutComparisonFood] = [:]
  @State private var loadFailed = false
  @State private var foodFailed = false
  @State private var loaded = false

  private var current: WorkoutComparisonSession? { WorkoutComparison.session(for: row) }
  private var selected: WorkoutComparisonSession? {
    earlier.first { $0.id == selectedID } ?? earlier.first
  }
  private var hidesNutrition: Bool { runtime.settings.hideNumbers }

  var body: some View {
    List {
      Group {
        Section {
          Text(explanation)
            .heliosFont(.footnote)
            .foregroundStyle(theme.palette.text.secondary.color)
            .fixedSize(horizontal: false, vertical: true)
        }
        if let current { sessionSection(current, title: "This workout") }
        pickerSection
        if let selected { sessionSection(selected, title: "Earlier session") }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(row.exercise?.name ?? "Compare")
    .toolbar(.visible, for: .navigationBar)
    .navigationBarTitleDisplayMode(.inline)
    .task { loadSessions() }
    .task(
      id: FoodKey(
        selected: selected?.id, hidden: hidesNutrition, zone: calendar.timeZone.identifier
      )
    ) { loadFood() }
  }

  private var explanation: String {
    let base = "Completed working sets of this lift at the same gym, as you logged them."
    if hidesNutrition { return "\(base) Food is hidden while Hide Calories and Weight is on." }
    return
      "\(base) Food is everything saved in the diary on each date. It isn't tied to a meal time and doesn't show what caused a difference."
  }

  @ViewBuilder private var pickerSection: some View {
    Section {
      if earlier.isEmpty {
        Text(
          !loaded
            ? "Looking for earlier sessions…"
            : loadFailed
              ? "Earlier sessions could not be loaded."
              : "No earlier finished session of this lift at this gym."
        )
        .heliosFont(.callout)
        .foregroundStyle(theme.palette.text.secondary.color)
      } else {
        Picker("Compare with", selection: $selectedID) {
          ForEach(earlier) { session in
            Text(sessionLabel(session)).tag(Optional(session.id))
          }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("workoutComparisonPicker")
      }
    }
  }

  // Built in its own function so the List stays easy to type-check (D108).
  @ViewBuilder private func sessionSection(
    _ session: WorkoutComparisonSession, title: String
  ) -> some View {
    let day = WorkoutComparison.day(of: session, calendar: calendar)
    Section {
      Text(session.workoutName).heliosFont(.bodyStrong)
        .fixedSize(horizontal: false, vertical: true)
      ForEach(Array(session.sets.enumerated()), id: \.element.id) { index, set in
        LabeledContent("Set \(index + 1)", value: reading(set))
          .accessibilityLabel("Set \(index + 1), \(weight(set)), \(set.repetitions) reps")
      }
      if !hidesNutrition { foodRows(food[day], day: day, isEarlier: session.id == selected?.id) }
    } header: {
      Text("\(title) · \(day.formatted(.dateTime.weekday(.abbreviated).month().day().year()))")
    }
  }

  @ViewBuilder private func foodRows(_ value: WorkoutComparisonFood?, day: Date, isEarlier: Bool)
    -> some View
  {
    switch value {
    case nil:
      Text(foodFailed ? "Food for this date could not be loaded." : "Loading food…")
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
    case .some(.noFoodLogged):
      VStack(alignment: .leading, spacing: 2) {
        Text("No food logged").heliosFont(.bodyStrong)
        Text("Nothing was saved in the diary for this date.")
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("workoutComparisonNoFood")
    case .some(.logged(let count, let missing, let totals)):
      VStack(alignment: .leading, spacing: 2) {
        Text("Daily food logged").heliosFont(.bodyStrong)
        Text("\(count) \(count == 1 ? "entry" : "entries") · \(energy.short(totals.calories))")
          .heliosFont(.callout)
        Text(
          "Protein \(grams(totals.protein)) · Carbs \(grams(totals.carbs)) · Fat \(grams(totals.fat))"
        )
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
        if missing > 0 {
          Text(
            "\(missing) \(missing == 1 ? "entry no longer has" : "entries no longer have") saved food details, so these totals are partial."
          )
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
      NavigationLink {
        WorkoutComparisonFoodDayView(day: day, allowsReuse: isEarlier)
      } label: {
        Label("Food logged this date", systemImage: "fork.knife")
      }
      .accessibilityIdentifier(
        isEarlier ? "workoutComparisonEarlierFoodDay" : "workoutComparisonFoodDay")
    }
  }

  private var energy: CaliberEnergyDisplay {
    CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale)
  }

  private func sessionLabel(_ session: WorkoutComparisonSession) -> String {
    "\(session.startedAt.formatted(.dateTime.month().day().year())) · \(session.workoutName)"
  }

  private func weight(_ set: WorkoutComparisonSet) -> String {
    let unit = runtime.settings.massUnit
    let value = unit.fromKilograms(set.weightKilograms)
    return "\(value.formatted(.number.precision(.fractionLength(0...1)))) \(unit.rawValue)"
  }

  private func reading(_ set: WorkoutComparisonSet) -> String {
    "\(weight(set)) × \(set.repetitions)"
  }

  private func grams(_ value: Double) -> String {
    "\(value.formatted(.number.precision(.fractionLength(0...1)))) g"
  }

  private func loadSessions() {
    do {
      earlier = try WorkoutComparison.earlierSessions(for: row, in: modelContext)
      if selectedID == nil { selectedID = earlier.first?.id }
    } catch {
      earlier = []
      loadFailed = true
    }
    loaded = true
  }

  /// Reads only the two shown dates, and nothing while numbers are hidden.
  private func loadFood() {
    food = [:]
    foodFailed = false
    guard !hidesNutrition else { return }
    let days = Set(
      [current, selected].compactMap { $0 }.map {
        WorkoutComparison.day(of: $0, calendar: calendar)
      })
    for day in days {
      do {
        food[day] = WorkoutComparison.food(
          for: try WorkoutComparison.entries(on: day, calendar: calendar, in: modelContext))
      } catch {
        foodFailed = true
      }
    }
  }

  private struct FoodKey: Equatable {
    let selected: UUID?
    let hidden: Bool
    let zone: String
  }
}

/// The dated food log and an optional route to review a meal for Today.
struct WorkoutComparisonFoodDayView: View {
  let day: Date
  let allowsReuse: Bool
  @Environment(\.modelContext) private var modelContext
  @Environment(\.calendar) private var calendar
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @EnvironmentObject private var runtime: FoundationRuntime
  @State private var entries: [DiaryEntry] = []
  @State private var copyRequest: DiaryCopyRequest?
  @State private var loadFailed = false

  var body: some View {
    List {
      Group {
        if runtime.settings.hideNumbers {
          Text("Food is hidden while Hide Calories and Weight is on.")
            .heliosFont(.callout)
            .foregroundStyle(theme.palette.text.secondary.color)
        } else if loadFailed {
          Text("Food for this date could not be loaded.")
            .heliosFont(.callout)
            .foregroundStyle(theme.palette.text.secondary.color)
        } else if entries.isEmpty {
          Text("No food logged").heliosFont(.callout)
        } else {
          ForEach(MealType.allCases) { meal in mealSection(meal) }
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month().day()))
    .toolbar(.visible, for: .navigationBar)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: runtime.settings.hideNumbers) { load() }
    .sheet(item: $copyRequest) { request in
      CopyDiaryView(request: request, calendar: calendar)
        .defersExternalWidgetNavigation()
    }
  }

  @ViewBuilder private func mealSection(_ meal: MealType) -> some View {
    let rows = entries.filter { $0.mealType == meal }
    if !rows.isEmpty {
      Section(meal.displayName) {
        ForEach(rows) { entry in
          VStack(alignment: .leading, spacing: 2) {
            Text(entry.foodItem?.name ?? "Deleted food").heliosFont(.bodyStrong)
              .fixedSize(horizontal: false, vertical: true)
            if let item = entry.foodItem {
              Text(
                "\(entry.quantity.formatted(.number.precision(.fractionLength(0...2)))) × \(item.servingDescription)"
              )
              .heliosFont(.footnote)
              .foregroundStyle(theme.palette.text.secondary.color)
              .fixedSize(horizontal: false, vertical: true)
            }
            Text(
              "\(energy.short(entry.calories)) · P \(grams(entry.protein)) · C \(grams(entry.carbs)) · F \(grams(entry.fat))"
            )
            .heliosFont(.footnote)
            .foregroundStyle(theme.palette.text.secondary.color)
            .fixedSize(horizontal: false, vertical: true)
          }
          .accessibilityElement(children: .combine)
        }
        if allowsReuse, !calendar.isDateInToday(day),
          rows.contains(where: { (try? DiaryRepeatLogger.preview(entries: [$0])) != nil })
        {
          Button {
            let today = Date.now
            guard !calendar.isDate(day, inSameDayAs: today) else { return }
            copyRequest = DiaryCopyRequest(date: today, meal: meal, sourceDate: day)
          } label: {
            Label("Review for Today", systemImage: "arrow.uturn.forward")
              .frame(minHeight: 48)
          }
          .accessibilityIdentifier("workoutReuseMeal-\(meal.rawValue)")
        }
      }
    }
  }

  private var energy: CaliberEnergyDisplay {
    CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale)
  }

  private func grams(_ value: Double) -> String {
    "\(value.formatted(.number.precision(.fractionLength(0...1)))) g"
  }

  private func load() {
    guard !runtime.settings.hideNumbers else {
      entries = []
      return
    }
    do {
      entries = try WorkoutComparison.entries(on: day, calendar: calendar, in: modelContext)
      loadFailed = false
    } catch {
      entries = []
      loadFailed = true
    }
  }
}
