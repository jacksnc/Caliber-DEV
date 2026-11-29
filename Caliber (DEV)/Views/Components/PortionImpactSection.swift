import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

/// A read-only preview fed by the same portion that the review screen would save.
struct PortionImpactSection: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.locale) private var locale
  @Environment(\.heliosTheme) private var theme
  @Environment(\.dynamicTypeSize) private var typeSize
  @EnvironmentObject private var runtime: FoundationRuntime
  @EnvironmentObject private var healthEnergy: HealthEnergyModel
  @Query private var entries: [DiaryEntry]
  @Query private var profiles: [UserProfile]
  let portion: MacroTotals?
  let date: Date

  var body: some View {
    if !runtime.settings.hideNumbers, let portion, let profile = profiles.first {
      let logged = MacroCalculator.totals(
        for: entries.filter { calendar.isDate($0.date, inSameDayAs: date) })
      let now = Date.now
      let energy = CaliberEnergyDisplay(unit: runtime.settings.energyUnit, locale: locale)
      let kcalGoal =
        calendar.isDate(date, inSameDayAs: now)
        ? healthEnergy.goal(base: profile.dailyCalorieGoal, at: now)?.total
        : profile.dailyCalorieGoal
      let rows = DiarySummaryMetric.allCases.compactMap { metric -> Row? in
        let goal = metric == .calories ? kcalGoal : metric.goal(in: profile)
        return PortionImpact(
          logged: metric.value(in: logged), portion: metric.value(in: portion), goal: goal
        ).map { Row(metric: metric, impact: $0) }
      }
      if !rows.isEmpty {
        Section {
          ForEach(rows) { row in
            impactRow(row, energy: energy)
          }
        } header: {
          Text("If you log this")
            .accessibilityIdentifier("portionImpactHeader")
        } footer: {
          Text(date, format: .dateTime.weekday().month().day())
            .environment(\.timeZone, calendar.timeZone)
        }
      }
    }
  }

  @ViewBuilder private func impactRow(_ row: Row, energy: CaliberEnergyDisplay) -> some View {
    let layout =
      typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
    layout {
      Text(row.metric.title).heliosFont(.bodyStrong)
      if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
      VStack(alignment: .leading, spacing: 3) {
        Text("Now: \(balance(row.impact.before, metric: row.metric, energy: energy))")
          .foregroundStyle(theme.palette.text.secondary.color)
        Text("After: \(balance(row.impact.after, metric: row.metric, energy: energy))")
      }
      .heliosFont(.footnote)
    }
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("portionImpact-\(row.metric.rawValue)")
  }

  private func balance(
    _ metric: DiaryNutritionMetric, metric kind: DiarySummaryMetric, energy: CaliberEnergyDisplay
  ) -> String {
    let unit = kind == .calories ? energy.symbol : "g"
    if let above = metric.aboveGoal, above > 0 {
      return "\(number(above, kind: kind, energy: energy)) \(unit) above goal"
    }
    guard let left = metric.remaining, left > 0 else { return "Goal reached" }
    return "\(number(left, kind: kind, energy: energy)) \(unit) left"
  }

  private func number(
    _ value: Double, kind: DiarySummaryMetric, energy: CaliberEnergyDisplay
  ) -> String {
    let amount = kind == .calories ? UnitFormatting.energy(value, unit: energy.unit) : value
    let text = UnitFormatting.number(amount < 0.05 ? 0.1 : amount, locale: locale)
    return amount < 0.05 ? "<" + text : text
  }

  private struct Row: Identifiable {
    let metric: DiarySummaryMetric
    let impact: PortionImpact
    var id: String { metric.id }
  }
}
