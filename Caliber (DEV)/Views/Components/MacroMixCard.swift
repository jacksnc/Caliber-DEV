import CaliberCore
import HeliosDesign
import SwiftUI

struct MacroMixCard: View {
  let totals: MacroTotals
  let profile: UserProfile?
  let hasEntries: Bool
  let isToday: Bool
  let openMetric: (MacroNutrient) -> Void

  @Environment(\.heliosTheme) private var theme
  @Environment(\.locale) private var locale
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var showsMethod = false

  private var logged: MacroGrams { MacroGrams(totals: totals) }
  private var mix: MacroMix? {
    guard let profile, hasEntries else { return nil }
    return MacroMix(
      logged: logged,
      goals: MacroGrams(
        protein: profile.proteinGoal, carbs: profile.carbGoal, fat: profile.fatGoal),
      isToday: isToday)
  }

  var body: some View {
    let result = mix
    VStack(alignment: .leading, spacing: 12) {
      Text("Macro mix score")
        .heliosFont(.section)
        .accessibilityAddTraits(.isHeader)
      if let result {
        Text("\(result.score) / 100")
          .heliosFont(.section)
          .monospacedDigit()
          .accessibilityLabel(Text("Macro mix score, \(result.score) out of 100"))
          .accessibilityIdentifier("macroMixScore")
        if result.isEarly {
          contextText("Based on early logs")
        }
        status(for: result.status)
      } else if !hasEntries {
        contextText("Nothing logged yet")
      } else if MacroNutrient.allCases.contains(where: { progress($0).goal == nil }) {
        contextText("Set three macro goals to see a score.")
      } else {
        contextText("No usable macros logged.")
      }
      if !isToday { contextText("Compared with your current goals") }
      tracks
      Button("How it’s calculated") { showsMethod = true }
        .heliosFont(.footnote)
        .frame(minHeight: 48)
        .accessibilityIdentifier("macroMixMethod")
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .sheet(isPresented: $showsMethod) {
      methodSheet(result)
        .defersExternalWidgetNavigation()
    }
  }

  @ViewBuilder private func status(for status: MacroMix.Status) -> some View {
    switch status {
    case .loggedTotals:
      contextText("Showing logged totals")
    case .earlyLogs:
      contextText("Projection appears after 25% of your combined macro target is logged.")
    case .aboveRangeNow(let nutrients):
      ForEach(nutrients, id: \.self) { nutrient in
        contextText("\(nutrient.title) above range now")
      }
    case .projected(let projection):
      if projection.below.isEmpty && projection.above.isEmpty {
        contextText("On track if this mix continues")
      } else {
        contextText("Projected if this mix continues")
        ForEach(projection.below, id: \.self) { nutrient in
          contextText("\(nutrient.title) projected below range")
        }
        ForEach(projection.above, id: \.self) { nutrient in
          contextText("\(nutrient.title) projected above range")
        }
      }
    }
  }

  @ViewBuilder private var tracks: some View {
    if typeSize.isAccessibilitySize {
      stackedTracks
    } else {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .top, spacing: 12) {
          ForEach(MacroNutrient.allCases, id: \.self) { track($0, compact: true) }
        }
        stackedTracks
      }
    }
  }

  private var stackedTracks: some View {
    VStack(spacing: 8) {
      ForEach(MacroNutrient.allCases, id: \.self) { track($0, compact: false) }
    }
  }

  private func track(_ nutrient: MacroNutrient, compact: Bool) -> some View {
    let metric = progress(nutrient)
    return Button {
      openMetric(nutrient)
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Text(nutrient.title).heliosFont(.bodyStrong)
        if let value = metric.value {
          Text("\(grams(value)) g logged").heliosFont(.footnote)
        }
        if let fraction = metric.progress {
          ProgressView(value: fraction)
            .tint(color(for: nutrient))
            .accessibilityHidden(true)
        }
        balance(metric)
      }
      .fixedSize(horizontal: compact, vertical: true)
      .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
    .accessibilityHint("Opens the nutrition detail card")
    .accessibilityIdentifier("macroMix-\(nutrient.rawValue)")
  }

  @ViewBuilder private func balance(_ metric: DiaryNutritionMetric) -> some View {
    if let over = metric.aboveGoal, over > 0 {
      contextText("\(grams(over)) g above goal")
    } else if let left = metric.remaining {
      if left > 0 {
        contextText("\(grams(left)) g left")
      } else {
        contextText("Goal reached")
      }
    } else if metric.goal == nil {
      contextText("Goal not set")
    } else {
      contextText("Amount unavailable")
    }
  }

  private func progress(_ nutrient: MacroNutrient) -> DiaryNutritionMetric {
    let goal: Double?
    switch nutrient {
    case .protein: goal = profile?.proteinGoal
    case .carbs: goal = profile?.carbGoal
    case .fat: goal = profile?.fatGoal
    }
    return DiaryNutritionMetric(value: logged[nutrient], goal: goal)
  }

  private func methodSheet(_ result: MacroMix?) -> some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          Text(
            "The score compares your logged protein, carb, and fat energy shares with your goal shares. Protein and carbs count as 4 kcal per gram and fat as 9. A higher score means the shares are closer."
          )
          Text(
            "The projection assumes you reach the combined energy implied by your macro goals and keep logging the same mix. Each projected amount is compared with a range of 10% either side of its goal."
          )
          if let result, case .projected(let projection) = result.status {
            ForEach(MacroNutrient.allCases, id: \.self) { nutrient in
              Text("\(nutrient.title): \(grams(projection.grams[nutrient])) g projected")
            }
          }
        }
        .heliosFont(.body)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
      }
      .caliberScreen()
      .navigationTitle("How it’s calculated")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { showsMethod = false }
        }
      }
    }
  }

  private func contextText(_ label: LocalizedStringKey) -> some View {
    Text(label)
      .heliosFont(.footnote)
      .foregroundStyle(theme.palette.text.secondary.color)
      .fixedSize(horizontal: false, vertical: true)
  }

  private func grams(_ amount: Double) -> String {
    if amount > 0 && amount < 0.05 {
      return "<" + 0.1.formatted(.number.locale(locale))
    }
    return amount.formatted(.number.precision(.fractionLength(0...1)).locale(locale))
  }

  private func color(for nutrient: MacroNutrient) -> Color {
    switch nutrient {
    case .protein: theme.palette.data.protein.color
    case .carbs: theme.palette.data.carbs.color
    case .fat: theme.palette.data.fat.color
    }
  }
}

extension MacroGrams {
  init(totals: MacroTotals) {
    self.init(protein: totals.protein, carbs: totals.carbs, fat: totals.fat)
  }
}

extension MacroNutrient {
  var title: String {
    switch self {
    case .protein: String(localized: "Protein")
    case .carbs: String(localized: "Carbs")
    case .fat: String(localized: "Fat")
    }
  }
}
