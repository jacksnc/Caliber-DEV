import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

/// One lift's finished sessions over the last four or eight weeks, ending on the
/// selected workout's date, with what the diary holds for each session's date.
/// Descriptive only: it shows no food totals and never says food caused a change.
struct TrainingBlockReviewView: View {
  let row: TrainingWorkoutExercise
  @Environment(\.modelContext) private var modelContext
  @Environment(\.calendar) private var calendar
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.heliosTheme) private var theme
  @EnvironmentObject private var runtime: FoundationRuntime
  @State private var length: TrainingBlockLength = .fourWeeks
  @State private var sessions: [TrainingBlockSession] = []
  @State private var diary: [Date: TrainingBlockDiaryDay] = [:]
  @State private var loaded = false
  @State private var loadFailed = false
  @State private var diaryFailed = false

  private var window: TrainingBlockWindow? {
    TrainingBlockReview.window(for: row, length: length, calendar: calendar)
  }
  private var unit: MassUnit { runtime.settings.massUnit }

  var body: some View {
    List {
      Group {
        Section {
          Text(
            "Review completed working sets at the same gym and the foods logged on each session date."
          )
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
        }
        blockSection
        sessionsSection
        if !sessions.isEmpty { coverageSection }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(row.exercise?.name ?? "Training block")
    .toolbar(.visible, for: .navigationBar)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: LoadKey(length: length, zone: calendar.timeZone.identifier)) { load() }
    .onChange(of: runtime.diaryDayReviews) { _, _ in load() }
  }

  // Each section is its own function so the List stays easy to type-check (D108).
  @ViewBuilder private var blockSection: some View {
    Section {
      if dynamicTypeSize.isAccessibilitySize {
        lengthPicker.pickerStyle(.menu)
      } else {
        lengthPicker.pickerStyle(.segmented)
      }
      if let window {
        LabeledContent("Dates", value: range(window))
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier("trainingBlockDates")
      }
      LabeledContent("Weight unit", value: unit.rawValue)
    } header: {
      Text("Block")
    }
  }

  private var lengthPicker: some View {
    Picker("Block length", selection: $length) {
      ForEach(TrainingBlockLength.allCases) { option in
        Text(option.title).tag(option)
      }
    }
    .accessibilityLabel("Block length")
    .accessibilityHint("Chooses how many weeks, ending on this workout's date, to review")
    .accessibilityIdentifier("trainingBlockLength")
  }

  @ViewBuilder private var sessionsSection: some View {
    Section {
      if sessions.isEmpty {
        Text(emptyMessage)
          .heliosFont(.callout)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier("trainingBlockEmpty")
      } else {
        ForEach(sessions) { session in sessionLink(session) }
      }
    } header: {
      Text("Sessions, newest first")
    }
  }

  private var emptyMessage: String {
    if !loaded { return "Looking for sessions…" }
    if loadFailed { return "Could not load sessions in this block." }
    if window == nil {
      return
        "This lift can't be reviewed as a block. Only finished weight and reps lifts with a completed working set can."
    }
    return "No finished session of this lift at this gym in these dates."
  }

  @ViewBuilder private func sessionLink(_ session: TrainingBlockSession) -> some View {
    let diaryDay = diary[session.day]
    NavigationLink {
      TrainingBlockSessionDetailView(
        session: session, diary: diaryDay, diaryFailed: diaryFailed, unit: unit)
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Text(sessionTitle(session)).heliosFont(.bodyStrong)
        Text(session.session.workoutName).heliosFont(.callout)
        Text(setsSummary(session.session.sets, unit: unit))
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
        TrainingBlockCoverageLabel(diary: diaryDay, failed: diaryFailed)
        if session.workoutsOnDay > 1 {
          Text("\(session.workoutsOnDay) workouts started on this date and share its diary.")
            .heliosFont(.footnote)
            .foregroundStyle(theme.palette.text.secondary.color)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding(.vertical, 2)
    }
    .accessibilityElement(children: .combine)
    .accessibilityHint("Shows the sets and the diary rows saved on this date")
    .accessibilityIdentifier(
      session.isSelected ? "trainingBlockSelectedSession" : "trainingBlockSession")
  }

  @ViewBuilder private var coverageSection: some View {
    let days = TrainingBlockReview.days(of: sessions)
    Section {
      if diaryFailed {
        Text("The diary could not be loaded for every date.")
          .heliosFont(.callout)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
      }
      ForEach(TrainingBlockCoverageLabel.order, id: \.self) { coverage in
        let count = days.filter { diary[$0]?.coverage == coverage }.count
        if count > 0 {
          LabeledContent(
            TrainingBlockCoverageLabel.title(coverage),
            value: "\(count) \(count == 1 ? "date" : "dates")")
        }
      }
    } header: {
      Text("Diary on session dates")
    } footer: {
      Text("Each date counts once, however many sessions share it.")
    }
  }

  private func sessionTitle(_ session: TrainingBlockSession) -> String {
    let date = session.day.formatted(.dateTime.weekday(.abbreviated).month().day().year())
    return session.isSelected ? "\(date) · This workout" : date
  }

  private func range(_ window: TrainingBlockWindow) -> String {
    let format = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
    return "\(window.start.formatted(format)) – \(window.lastDay.formatted(format))"
  }

  private func load() {
    loadFailed = false
    diaryFailed = false
    do {
      sessions = try TrainingBlockReview.sessions(
        for: row, length: length, calendar: calendar, in: modelContext)
    } catch {
      sessions = []
      loadFailed = true
    }
    var days: [Date: TrainingBlockDiaryDay] = [:]
    for day in TrainingBlockReview.days(of: sessions) {
      do {
        days[day] = try TrainingBlockReview.diaryDay(
          on: day, mark: runtime.diaryReview(on: day, calendar: calendar), calendar: calendar,
          in: modelContext)
      } catch {
        diaryFailed = true
      }
    }
    diary = days
    loaded = true
  }

  private struct LoadKey: Equatable {
    let length: TrainingBlockLength
    let zone: String
  }
}

/// "80 kg × 5, 82.5 kg × 5" in the display unit, from the stored kilograms.
private func setsSummary(_ sets: [WorkoutComparisonSet], unit: MassUnit) -> String {
  let count = "\(sets.count) working \(sets.count == 1 ? "set" : "sets")"
  return "\(count): " + sets.map { setReading($0, unit: unit) }.joined(separator: ", ")
}

private func setWeight(_ set: WorkoutComparisonSet, unit: MassUnit) -> String {
  let value = unit.fromKilograms(set.weightKilograms)
  return "\(value.formatted(.number.precision(.fractionLength(0...1)))) \(unit.rawValue)"
}

private func setReading(_ set: WorkoutComparisonSet, unit: MassUnit) -> String {
  "\(setWeight(set, unit: unit)) × \(set.repetitions)"
}

/// The diary state in words with a symbol, so it never depends on color alone.
private struct TrainingBlockCoverageLabel: View {
  let diary: TrainingBlockDiaryDay?
  let failed: Bool
  @Environment(\.heliosTheme) private var theme

  static let order: [DiaryDayCoverage] = [.finished, .partial, .unreviewed, .noEntries]

  static func title(_ coverage: DiaryDayCoverage) -> String {
    switch coverage {
    case .noEntries: "No food logged"
    case .unreviewed: "Food logged, day not reviewed"
    case .partial: "Food logged, marked partial"
    case .finished: "Food logged, marked finished"
    }
  }

  static func symbol(_ coverage: DiaryDayCoverage) -> String {
    switch coverage {
    case .noEntries: "circle.dashed"
    case .unreviewed: "circle"
    case .partial: "circle.lefthalf.filled"
    case .finished: "checkmark.circle"
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      if let diary {
        Label(Self.title(diary.coverage), systemImage: Self.symbol(diary.coverage))
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.primary.color)
        if diary.missingFoodCount > 0 {
          Label(
            diary.missingFoodCount == 1
              ? "One row's food is no longer saved"
              : "Some rows' food is no longer saved",
            systemImage: "exclamationmark.triangle"
          )
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
        }
      } else {
        Label(
          failed ? "Diary for this date could not be loaded" : "Loading diary…",
          systemImage: "questionmark.circle"
        )
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }
}

/// The source sets of one session and the diary rows saved on its date, by name.
private struct TrainingBlockSessionDetailView: View {
  let session: TrainingBlockSession
  let diary: TrainingBlockDiaryDay?
  let diaryFailed: Bool
  let unit: MassUnit
  @Environment(\.heliosTheme) private var theme
  @EnvironmentObject private var runtime: FoundationRuntime

  var body: some View {
    List {
      Group {
        setsSection
        diarySection
        if let diary, !diary.rows.isEmpty { mealSections(diary) }
        if !runtime.settings.hideNumbers, let diary, !diary.rows.isEmpty {
          Section {
            NavigationLink {
              WorkoutComparisonFoodDayView(day: session.day, allowsReuse: false)
            } label: {
              Label("Food details for this date", systemImage: "fork.knife")
            }
            .accessibilityHint("Shows the amounts saved on this date")
            .accessibilityIdentifier("trainingBlockFoodDetails")
          }
        }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(session.day.formatted(.dateTime.weekday(.abbreviated).month().day()))
    .toolbar(.visible, for: .navigationBar)
    .navigationBarTitleDisplayMode(.inline)
  }

  @ViewBuilder private var setsSection: some View {
    Section {
      Text(session.session.workoutName).heliosFont(.bodyStrong)
        .fixedSize(horizontal: false, vertical: true)
      ForEach(Array(session.session.sets.enumerated()), id: \.element.id) { index, set in
        LabeledContent("Set \(index + 1)", value: setReading(set, unit: unit))
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(
            "Set \(index + 1), \(setWeight(set, unit: unit)), \(set.repetitions) reps")
      }
    } header: {
      Text(setsHeader)
    } footer: {
      Text("Completed working sets only, as you logged them.")
    }
  }

  private var setsHeader: String {
    let base = "Sets in \(unit.rawValue)"
    return session.isSelected ? "This workout · \(base)" : base
  }

  @ViewBuilder private var diarySection: some View {
    Section {
      TrainingBlockCoverageLabel(diary: diary, failed: diaryFailed)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("trainingBlockDiaryCoverage")
      if session.workoutsOnDay > 1 {
        Text(
          "\(session.workoutsOnDay) workouts started on this date. They all share this diary date."
        )
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
        .fixedSize(horizontal: false, vertical: true)
      }
    } header: {
      Text("Diary · \(session.day.formatted(.dateTime.weekday(.abbreviated).month().day().year()))")
    } footer: {
      Text(
        "Foods saved on the date this workout started, grouped by diary meal."
      )
    }
  }

  // One function per meal, as in WorkoutComparisonView: Swift 6.1 (Xcode 16.4)
  // could not type-check the `let` and `if` inside the ForEach closure.
  private func mealSections(_ diary: TrainingBlockDiaryDay) -> some View {
    ForEach(MealType.allCases) { meal in mealSection(meal, in: diary) }
  }

  @ViewBuilder private func mealSection(_ meal: MealType, in diary: TrainingBlockDiaryDay)
    -> some View
  {
    let rows = diary.rows.filter { $0.meal == meal }
    if !rows.isEmpty {
      Section(meal.displayName) {
        ForEach(rows) { row in diaryRow(row) }
      }
    }
  }

  private func diaryRow(_ row: TrainingBlockFoodRow) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(row.name ?? "Deleted food").heliosFont(.bodyStrong)
      if row.isMissingFood {
        Text("This row's food is no longer saved.")
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
  }
}
