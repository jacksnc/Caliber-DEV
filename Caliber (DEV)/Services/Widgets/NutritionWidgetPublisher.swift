import CaliberCore
import OSLog
import SwiftData
import SwiftUI

#if canImport(WidgetKit)
  import WidgetKit
#endif

/// No app database is exposed to the extension. Only an explicitly enabled daily cache is shared.
struct NutritionWidgetPublisher: View {
  private static let logger = Logger(subsystem: "Caliber", category: "NutritionWidget")

  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.modelContext) private var context
  @Environment(\.scenePhase) private var phase
  @AppStorage("widgets.shareNutrition.v1") private var sharesNutrition = false
  @AppStorage("widgets.shareMacroGoals.v1") private var sharesMacroGoals = false
  @State private var lastSnapshot: NutritionWidgetSnapshot?

  var body: some View {
    Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
      .onAppear { publish() }
      .onChange(of: sharesNutrition) { _, _ in publish() }
      .onChange(of: sharesMacroGoals) { _, enabled in publish(revokingGoals: !enabled) }
      .onChange(of: runtime.settings.hideNumbers) { _, _ in publish() }
      .onChange(of: runtime.isDemoMode) { _, _ in publish() }
      .onChange(of: phase) { _, value in if value == .active { publish() } }
      .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in publish()
      }
      .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
        publish()
      }
      .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
        // Let SwiftData finish its successful-save notification before checking hasChanges.
        Task { @MainActor in
          await Task.yield()
          publish()
        }
      }
  }

  private func publish(revokingGoals: Bool = false) {
    let store: NutritionWidgetSnapshotStore
    if runtime.testing {
      store = NutritionWidgetSnapshotStore(
        directory: FileManager.default.temporaryDirectory.appendingPathComponent("CaliberWidgetQA"))
    } else {
      guard
        let container = FileManager.default.containerURL(
          forSecurityApplicationGroupIdentifier: NutritionWidgetSnapshotStore.appGroupIdentifier)
      else { return }
      store = NutritionWidgetSnapshotStore(appGroupContainer: container)
    }
    guard sharesNutrition, !runtime.settings.hideNumbers, !runtime.isDemoMode else {
      clear(store)
      return
    }
    // Defer writes while iOS is locking or backgrounding Caliber. A save or
    // the next foreground transition can retry without interrupting the user.
    guard phase == .active, !context.hasChanges else {
      if !sharesMacroGoals, revokingGoals || store.read()?.macroGoals != nil {
        clear(store)
      }
      return
    }
    do {
      let now = Date.now
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = .current
      let start = calendar.startOfDay(for: now)
      guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }
      let descriptor = FetchDescriptor<DiaryEntry>(
        predicate: #Predicate { $0.date >= start && $0.date < end })
      let totals = MacroCalculator.totals(for: try context.fetch(descriptor))
      let values = NutritionWidgetValues(
        calories: totals.calories, proteinGrams: totals.protein,
        carbohydrateGrams: totals.carbs, fatGrams: totals.fat)
      var goals: NutritionWidgetMacroGoals?
      if sharesMacroGoals, let profile = try context.fetch(FetchDescriptor<UserProfile>()).first {
        goals = NutritionWidgetMacroGoals(
          protein: profile.proteinGoal, carbs: profile.carbGoal, fat: profile.fatGoal)
      }
      // Avoid consuming reload budget on unrelated saves while the same cache is fresh.
      if lastSnapshot?.nutrition == values,
        lastSnapshot?.macroGoals == goals, !revokingGoals,
        lastSnapshot?.displayState(at: now) == .current
      {
        return
      }
      let snapshot = NutritionWidgetSnapshot.daily(nutrition: values, macroGoals: goals, at: now)
      guard snapshot.displayState(at: now) == .current else {
        try store.clear()
        lastSnapshot = nil
        reload()
        return
      }
      try store.write(snapshot)
      lastSnapshot = snapshot
      reload()
    } catch {
      try? store.clear()
      lastSnapshot = nil
      reload()
      logFailure("refresh", error)
    }
  }

  private func clear(_ store: NutritionWidgetSnapshotStore) {
    do {
      try store.clear()
      lastSnapshot = nil
      reload()
    } catch {
      logFailure("cache removal", error)
    }
  }

  private func logFailure(_ operation: String, _ error: Error) {
    let code = (error as NSError).code
    Self.logger.error(
      "Widget \(operation, privacy: .public) failed (code \(code, privacy: .public)).")
  }

  private func reload() {
    #if canImport(WidgetKit)
      WidgetCenter.shared.reloadTimelines(ofKind: "CaliberNutritionWidget")
    #endif
  }
}
