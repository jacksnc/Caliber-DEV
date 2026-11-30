import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

struct TodayStreakHeader: View {
  let day: Date
  let entries: [DiaryEntry]
  let profile: UserProfile?
  let onOpenDay: (Date) -> Void

  @AppStorage("today.showNutritionStreaks.v1") private var showsStreaks = false
  @Environment(\.calendar) private var calendar
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.heliosTheme) private var theme
  @ScaledMetric(relativeTo: .caption) private var markerHeight = 16.0
  @Query(sort: \NutritionGoalSetup.updatedAt, order: .reverse) private var setups:
    [NutritionGoalSetup]
  @State private var showsSettings = false

  private var summary: NutritionStreaks {
    let logs = entries.compactMap { entry -> NutritionStreaks.FoodLog? in
      guard entry.foodItem != nil else { return nil }
      if !entry.quantity.isFinite || entry.quantity <= 0 {
        return .init(date: entry.date, calories: .nan, macros: .init(protein: 0, carbs: 0, fat: 0))
      }
      return .init(
        date: entry.date, calories: entry.calories,
        macros: .init(protein: entry.protein, carbs: entry.carbs, fat: entry.fat))
    }
    let goals = profile.map {
      MacroGrams(protein: $0.proteinGoal, carbs: $0.carbGoal, fat: $0.fatGoal)
    }
    return NutritionStreaks(
      logs: logs, goals: goals, calorieGoal: profile?.dailyCalorieGoal, now: day, calendar: calendar
    )
  }

  var body: some View {
    let result = summary
    VStack(alignment: .leading, spacing: 12) {
      ViewThatFits(in: .horizontal) {
        HStack {
          heading
          Spacer(minLength: 8)
          settingsButton
        }
        VStack(alignment: .leading, spacing: 4) {
          heading
          settingsButton
        }
      }
      week(result)
      if showsStreaks {
        if result.hidesStreaks {
          Text(
            "Streaks are paused. If changes to your nutrition are a concern, a clinician or registered dietitian can help."
          )
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier("todayStreaksPaused")
        } else {
          Divider()
          counters(result)
        }
      }
    }
    .padding(12)
    .background { GlassBackground(level: .base, cornerRadius: 20) }
    .sheet(isPresented: $showsSettings) {
      NavigationStack {
        Form {
          Section {
            Toggle("Show nutrition streaks", isOn: $showsStreaks)
              .accessibilityIdentifier("todayStreaksToggle")
          } footer: {
            Text("Streaks are optional. The last seven days still show which dates have food logs.")
          }
          Section("Logging streak") {
            Text(
              "Counts consecutive calendar days with at least one food logged. Yesterday’s streak stays visible until you log today."
            )
          }
          Section("Macro goal streak") {
            Text(
              "Counts consecutive completed days through yesterday when protein, carbs, and fat each finished within 10% above or below your current goals. Editing your logs or goals updates the streak."
            )
            Text(
              "A checkmark means all three macros are in range. A dot means food was logged. Today’s checkmark shows progress so far."
            )
          }
        }
        .caliberScreen()
        .navigationTitle("Nutrition Streaks")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { showsSettings = false }
              .accessibilityIdentifier("todayStreaksDone")
          }
        }
      }
      .defersExternalWidgetNavigation()
    }
  }

  private var heading: some View {
    Text("Last 7 Days")
      .heliosFont(.bodyStrong)
      .fixedSize()
      .accessibilityAddTraits(.isHeader)
  }

  private var settingsButton: some View {
    Button {
      showsSettings = true
    } label: {
      Label("Streaks", systemImage: "chart.bar.xaxis")
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.accent.base.color)
        .fixedSize()
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("todayStreaksSettings")
  }

  private func week(_ result: NutritionStreaks) -> some View {
    let dates = DiaryDay.recentDates(ending: day, calendar: calendar)
    return Group {
      if typeSize.isAccessibilitySize {
        weekGrid(dates, result: result, columns: 4, spacing: 4)
      } else {
        ViewThatFits(in: .horizontal) {
          weekGrid(dates, result: result, columns: 7, spacing: 1)
            .frame(minWidth: 7 * 44 + 6)
          weekGrid(dates, result: result, columns: 4, spacing: 4)
        }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("todayNutritionWeek")
  }

  private func weekGrid(
    _ dates: [Date], result: NutritionStreaks, columns: Int, spacing: CGFloat
  ) -> some View {
    LazyVGrid(
      columns: Array(repeating: GridItem(.flexible(minimum: 44), spacing: spacing), count: columns),
      spacing: 8
    ) {
      ForEach(Array(dates.enumerated()), id: \.element) { index, date in
        let current = calendar.isDate(date, inSameDayAs: result.today)
        let status = result.status(on: date, includesGoalStatus: showsStreaks)
        Button {
          onOpenDay(date)
        } label: {
          dayCell(date, current: current, status: status)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).month().day().year()))
        .accessibilityValue(statusText(status, current: current))
        .accessibilityHint("Opens food logged on this date")
        .accessibilityAddTraits(current ? .isSelected : [])
        .accessibilityIdentifier(
          current
            ? "todayNutritionWeekCurrentDay" : "todayNutritionWeekDay-\(dates.count - 1 - index)")
      }
    }
  }

  private func dayCell(
    _ date: Date, current: Bool, status: NutritionStreaks.DayStatus
  ) -> some View {
    let palette = theme.palette
    let shape = RoundedRectangle(cornerRadius: 10)
    return VStack(spacing: 4) {
      Text(date, format: .dateTime.weekday(.narrow))
        .heliosFont(.caption)
        .foregroundStyle(palette.text.secondary.color)
      Text(date, format: .dateTime.day())
        .heliosFont(.bodyStrong)
        .monospacedDigit()
      Image(systemName: marker(for: status))
        .font(.caption.weight(.semibold))
        .frame(minHeight: markerHeight)
        .foregroundStyle(
          status == .withinGoals ? palette.accent.base.color : palette.text.secondary.color)
    }
    .frame(maxWidth: .infinity, minHeight: 44)
    .padding(.vertical, 6)
    .background {
      if current {
        shape.fill(palette.accent.base.color.opacity(0.12))
        shape.strokeBorder(palette.accent.base.color, lineWidth: 1)
      }
    }
    .contentShape(Rectangle())
  }

  private func marker(for status: NutritionStreaks.DayStatus) -> String {
    switch status {
    case .withinGoals: "checkmark.circle.fill"
    case .logged: "smallcircle.filled.circle"
    case .noLog: "circle.dashed"
    case .future: "minus"
    }
  }

  private func statusText(_ status: NutritionStreaks.DayStatus, current: Bool) -> Text {
    switch status {
    case .withinGoals: current ? Text("Macros in range so far") : Text("Macros in range")
    case .logged: Text("Food logged")
    case .noLog: Text("No food logged")
    case .future: Text("Upcoming")
    }
  }

  private func counters(_ result: NutritionStreaks) -> some View {
    let layout =
      typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    return layout {
      counter(
        "Logging streak", days: result.loggingDays, detail: "Food logged", id: "todayLoggingStreak")
      counter(
        "Macro goal streak", days: result.macroGoalDays, detail: "Through yesterday · ±10%",
        id: "todayMacroStreak")
    }
  }

  private func counter(
    _ title: LocalizedStringKey, days: Int?, detail: LocalizedStringKey, id: String
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title).heliosFont(.bodyStrong)
      if let days {
        (days == 1 ? Text("1 day") : Text("\(days) days"))
          .heliosFont(.section)
          .monospacedDigit()
      } else {
        Text("Set macro goals").heliosFont(.footnote)
      }
      if days != nil {
        Text(detail)
          .heliosFont(.caption)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(id)
  }
}
