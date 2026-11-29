import CaliberCore
import Charts
import HeliosDesign
import SwiftUI

/// The one filter row above the Progress charts (look book: 7D · 30D · 90D · All).
enum ProgressRange: String, CaseIterable, Identifiable {
  case week = "7D"
  case month = "30D"
  case quarter = "90D"
  case all = "All"

  var id: String { rawValue }

  var days: Int? {
    switch self {
    case .week: 7
    case .month: 30
    case .quarter: 90
    case .all: nil
    }
  }

  var spokenName: String {
    switch self {
    case .week: "7 days"
    case .month: "30 days"
    case .quarter: "90 days"
    case .all: "All time"
    }
  }

  func contains(_ date: Date, now: Date = .now) -> Bool {
    guard let days, let start = Calendar.current.date(byAdding: .day, value: -days, to: now)
    else { return true }
    return date >= start
  }
}

struct ProgressRangePicker: View {
  @Binding var selection: ProgressRange
  @Environment(\.heliosTheme) private var theme
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    // Two columns keep "30D" together at accessibility sizes, without shrinking text.
    let columns = Array(
      repeating: GridItem(.flexible(), spacing: 2), count: typeSize.isAccessibilitySize ? 2 : 4)
    LazyVGrid(columns: columns, spacing: 2) {
      ForEach(ProgressRange.allCases) { range in
        let isSelected = range == selection
        Button {
          selection = range
        } label: {
          Text(range.rawValue)
            .heliosFont(.callout)
            .foregroundStyle(
              isSelected ? theme.palette.accent.base.color : theme.palette.text.secondary.color
            )
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
              if isSelected { HeliosSegmentHighlight(cornerRadius: 12) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(range.spokenName)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("progressRange-" + range.rawValue)
      }
    }
    .padding(4)
    .background { HeliosSegmentTrack(cornerRadius: 16) }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Weight trend range")
  }
}

/// Show self-reported diary coverage alongside the observed nutrition averages.
struct NutritionWeekCoverageCard: View {
  let entries: [DiaryEntry]
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.calendar) private var calendar
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.heliosTheme) private var theme

  var body: some View {
    TimelineView(.periodic(from: .now, by: 60)) { clock in
      let summary = NutritionWeekSummary(
        entries: entries, now: clock.date, calendar: calendar, reviews: runtime.diaryDayReviews)
      VStack(alignment: .leading, spacing: 12) {
        Text("Diary coverage").heliosFont(.section).accessibilityAddTraits(.isHeader)
        Text(
          "\(summary.loggedDayCount) of \(summary.days.count) days logged · \(summary.finishedDayCount) marked finished"
        )
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
        .accessibilityIdentifier("progressCoverageSummary")
        if typeSize.isAccessibilitySize {
          VStack(alignment: .leading, spacing: 10) {
            ForEach(summary.days) { day in
              VStack(alignment: .leading, spacing: 4) {
                Text(day.date, format: .dateTime.weekday(.wide).month().day())
                  .heliosFont(.bodyStrong)
                Label(title(day.coverage), systemImage: symbol(day.coverage))
                  .heliosFont(.callout)
              }
              .accessibilityElement(children: .combine)
            }
          }
        } else {
          HStack(spacing: 2) {
            ForEach(summary.days) { day in
              VStack(spacing: 6) {
                Text(day.date, format: .dateTime.weekday(.narrow))
                Image(systemName: symbol(day.coverage))
                  .foregroundStyle(iconColor(day.coverage))
              }
              .heliosFont(.callout)
              .frame(maxWidth: .infinity)
              .accessibilityElement(children: .ignore)
              .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).month().day()))
              .accessibilityValue(Text(title(day.coverage)))
            }
          }
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { legend }
            VStack(alignment: .leading, spacing: 6) { legend }
          }
        }
        Text("Averages below include every logged day, even partial or unreviewed days.")
          .heliosFont(.caption)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private var legend: some View {
    ForEach([DiaryDayCoverage.finished, .partial, .unreviewed, .noEntries], id: \.self) { state in
      Label(title(state), systemImage: symbol(state))
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
    }
  }

  private func title(_ state: DiaryDayCoverage) -> LocalizedStringKey {
    switch state {
    case .finished: "Finished"
    case .partial: "Partial"
    case .unreviewed: "Unreviewed"
    case .noEntries: "No entries"
    }
  }

  private func symbol(_ state: DiaryDayCoverage) -> String {
    switch state {
    case .finished: "checkmark.circle.fill"
    case .partial: "circle.lefthalf.filled"
    case .unreviewed: "circle.dotted"
    case .noEntries: "minus.circle"
    }
  }

  private func iconColor(_ state: DiaryDayCoverage) -> Color {
    state == .finished ? theme.palette.accent.base.color : theme.palette.text.secondary.color
  }
}

/// Overview charts use saved diary totals, with a visible gap for an unlogged day.
struct CaloriesWeekCard: View {
  let entries: [DiaryEntry]
  let goal: Double?
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.calendar) private var calendar
  @Environment(\.heliosTheme) private var theme

  var body: some View {
    TimelineView(.periodic(from: .now, by: 60)) { clock in
      NutritionWeekChart(
        title: "Calories",
        summary: NutritionWeekSummary(entries: entries, now: clock.date, calendar: calendar),
        metric: \.calories,
        unit: runtime.settings.energyUnit.rawValue, color: theme.palette.data.energy.color,
        multiplier: runtime.settings.energyUnit == .kilojoules ? 4.184 : 1,
        goal: goal
      )
      .accessibilityIdentifier("progressCalories")
    }
  }
}

struct MacroWeekCard: View {
  let entries: [DiaryEntry]
  @Environment(\.calendar) private var calendar
  @Environment(\.heliosTheme) private var theme

  var body: some View {
    TimelineView(.periodic(from: .now, by: 60)) { clock in
      let summary = NutritionWeekSummary(entries: entries, now: clock.date, calendar: calendar)
      VStack(spacing: 24) {
        NutritionWeekChart(
          title: "Protein", summary: summary, metric: \.protein, unit: "g",
          color: theme.palette.data.protein.color)
        Divider()
        NutritionWeekChart(
          title: "Carbs", summary: summary, metric: \.carbs, unit: "g",
          color: theme.palette.data.carbs.color)
        Divider()
        NutritionWeekChart(
          title: "Fat", summary: summary, metric: \.fat, unit: "g",
          color: theme.palette.data.fat.color)
      }
      .accessibilityIdentifier("progressMacroWeek")
    }
  }
}

private struct NutritionWeekChart: View {
  let title: LocalizedStringKey
  let summary: NutritionWeekSummary
  let metric: KeyPath<MacroTotals, Double>
  let unit: String
  let color: Color
  var multiplier: Double = 1
  var goal: Double? = nil
  @Environment(\.heliosTheme) private var theme
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var typeSize
  @ScaledMetric(relativeTo: .footnote) private var chartHeight = 108.0

  private var maximum: Double {
    max(1, summary.days.map { $0.totals[keyPath: metric] * multiplier }.max() ?? 0)
  }

  private func number(_ value: Double) -> String {
    UnitFormatting.number(value, locale: locale, fractionDigits: 0)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title).heliosFont(.section).accessibilityAddTraits(.isHeader)
      if typeSize.isAccessibilitySize {
        average
        bars
      } else {
        ViewThatFits(in: .horizontal) {
          HStack(alignment: .center, spacing: 20) {
            average.frame(width: 116, alignment: .leading)
            bars.frame(minWidth: 180)
          }
          VStack(alignment: .leading, spacing: 16) {
            average
            bars
          }
        }
      }
      Text("\(summary.loggedDayCount) of 7 days logged · today so far")
        .heliosFont(.footnote)
        .foregroundStyle(theme.palette.text.secondary.color)
      Text("Dashed bars mean no logs. A dash at the base means a logged zero.")
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
        .fixedSize(horizontal: false, vertical: true)
      if let goal, goal.isFinite, goal > 0 {
        Text("Current daily goal: \(number(goal * multiplier)) \(unit)")
          .heliosFont(.caption)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
  }

  private var average: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Logged-day avg").heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
      if let value = summary.average(metric) {
        Text("\(number(value * multiplier)) \(unit)").heliosFont(.section).monospacedDigit()
      } else {
        Text("No logs yet").heliosFont(.bodyStrong)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
  }

  private var bars: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .bottom, spacing: 8) {
        ForEach(summary.days) { day in
          let value = max(0, day.totals[keyPath: metric] * multiplier)
          VStack(spacing: 8) {
            GeometryReader { proxy in
              ZStack(alignment: .bottom) {
                Capsule().fill(theme.palette.text.primary.color.opacity(0.06))
                if day.hasEntries {
                  if value > 0 {
                    Capsule().fill(color)
                      .frame(height: max(3, proxy.size.height * min(value / maximum, 1)))
                  } else {
                    RoundedRectangle(cornerRadius: 2).fill(color).frame(height: 3)
                  }
                } else {
                  Capsule().strokeBorder(
                    theme.palette.text.secondary.color,
                    style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
              }
            }
            .frame(height: chartHeight)
            Text(day.date, format: .dateTime.weekday(.narrow)).heliosFont(.caption)
              .foregroundStyle(theme.palette.text.secondary.color)
          }
          .frame(maxWidth: .infinity)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).month().day()))
          .accessibilityValue(day.hasEntries ? "\(number(value)) \(unit) logged" : "No food logged")
        }
      }
      Text("Scale: 0–\(number(maximum)) \(unit)")
        .heliosFont(.caption)
        .foregroundStyle(theme.palette.text.secondary.color)
    }
  }
}

/// "Macro split": the share of calories from protein, carbs and fat over seven days, as one
/// stacked bar with labelled segments.
struct MacroSplitCard: View {
  let entries: [DiaryEntry]
  @Environment(\.heliosTheme) private var theme
  @Environment(\.locale) private var locale

  var body: some View {
    let since =
      Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: .now))
      ?? .now
    let totals = MacroCalculator.totals(for: entries.filter { $0.date >= since })
    let parts = [
      ("Protein", totals.protein, totals.protein * 4, theme.palette.data.protein.color),
      ("Carbs", totals.carbs, totals.carbs * 4, theme.palette.data.carbs.color),
      ("Fat", totals.fat, totals.fat * 9, theme.palette.data.fat.color),
    ]
    let energy = parts.reduce(0) { $0 + $1.2 }
    VStack(alignment: .leading, spacing: HeliosTokens.space(3)) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text("Macro split").heliosFont(.section).accessibilityAddTraits(.isHeader)
          Spacer(minLength: 8)
          splitDetail
        }
        VStack(alignment: .leading, spacing: 4) {
          Text("Macro split").heliosFont(.section).accessibilityAddTraits(.isHeader)
          splitDetail
        }
      }
      if energy > 0 {
        GeometryReader { proxy in
          HStack(spacing: 2) {
            ForEach(parts.indices, id: \.self) { index in
              RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(parts[index].3)
                .frame(width: max(0, (proxy.size.width - 4) * parts[index].2 / energy))
            }
          }
        }
        .frame(height: 22)
        .accessibilityHidden(true)
        ViewThatFits(in: .horizontal) {
          HStack(alignment: .top) { legend(parts, energy: energy) }
          VStack(alignment: .leading) { legend(parts, energy: energy) }
        }
      } else {
        Text("Log food to see where your calories come from.")
          .heliosFont(.callout)
          .foregroundStyle(theme.palette.text.secondary.color)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("progressMacroSplit")
  }

  private var splitDetail: some View {
    Text("Share of calories, 7-day average")
      .heliosFont(.footnote)
      .foregroundStyle(theme.palette.text.secondary.color)
      .fixedSize(horizontal: false, vertical: true)
  }

  @ViewBuilder
  private func legend(_ parts: [(String, Double, Double, Color)], energy: Double) -> some View {
    ForEach(parts.indices, id: \.self) { index in
      let part = parts[index]
      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: HeliosTokens.space(1)) {
          Circle().fill(part.3).frame(width: 8, height: 8).accessibilityHidden(true)
          Text(LocalizedStringKey(part.0)).heliosFont(.metricLabel)
            .foregroundStyle(theme.palette.text.secondary.color)
        }
        HStack(alignment: .firstTextBaseline, spacing: HeliosTokens.space(1)) {
          Text("\(Int((part.2 / energy * 100).rounded()))%").heliosFont(.bodyStrong)
          Text("\(UnitFormatting.number(part.1 / 7, locale: locale, fractionDigits: 0)) g")
            .heliosFont(.footnote)
            .foregroundStyle(theme.palette.text.secondary.color)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}
