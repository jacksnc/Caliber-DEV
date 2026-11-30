import CaliberCore
import HeliosDesign
import SwiftData
import SwiftUI

struct TrainHomeView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(\.heliosTheme) private var theme
  @EnvironmentObject private var runtime: FoundationRuntime
  @Query(sort: \TrainingWorkout.startedAt, order: .reverse) private var workouts: [TrainingWorkout]
  @State private var newWorkout: TrainingWorkout?
  @State private var showingNewWorkout = false
  @State private var message: String?

  private var activeWorkout: TrainingWorkout? { workouts.first(where: \.isActive) }
  private var history: [TrainingWorkout] { workouts.filter { !$0.isActive } }

  var body: some View {
    NavigationStack {
      List {
        Group {
          Section {
            if let activeWorkout {
              NavigationLink {
                ActiveWorkoutView(workout: activeWorkout)
              } label: {
                // V2 "Continue workout": the session name, then what is logged so far.
                VStack(alignment: .leading, spacing: 4) {
                  Label("Resume Workout", systemImage: "play.fill")
                    .heliosFont(.section)
                    .foregroundStyle(theme.palette.accent.base.color)
                  Text(activeWorkout.name).heliosFont(.bodyStrong)
                    .foregroundStyle(theme.palette.text.primary.color)
                    .fixedSize(horizontal: false, vertical: true)
                  Text(
                    "\(activeWorkout.completedSets.count) completed sets · started \(activeWorkout.startedAt.formatted(date: .omitted, time: .shortened))"
                  )
                  .heliosFont(.footnote)
                  .foregroundStyle(theme.palette.text.secondary.color)
                  .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .glassCard(level: .base, cornerRadius: 22, padding: HeliosTokens.space(3))
              }
              .listRowInsets(trainCardInsets)
              .listRowBackground(Color.clear)
              .listRowSeparator(.hidden)
              .accessibilityIdentifier("resumeWorkout")
            } else {
              startCard(last: history.first)
                .glassCard(level: .base, cornerRadius: 22, padding: HeliosTokens.space(3))
                .listRowInsets(trainCardInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
          } header: {
            CaliberHeader("Train", identifier: "Train", referenceLayout: true)
              .caliberSectionHeader()
          }

          Section {
            NavigationLink {
              ExerciseLibraryView()
            } label: {
              Label("Exercises", systemImage: "figure.strengthtraining.traditional")
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .glassCard(level: .base, cornerRadius: 22, padding: HeliosTokens.space(3))
            }
            .listRowInsets(trainCardInsets)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
          } header: {
            Text("Library")
              .textCase(nil)
              .heliosFont(.section)
              .foregroundStyle(theme.palette.text.primary.color)
          }

          Section {
            if history.isEmpty {
              Text("Finished workouts will appear here.")
                .heliosFont(.callout)
                .foregroundStyle(theme.palette.text.secondary.color)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
              ForEach(history.prefix(20)) { workout in
                NavigationLink {
                  WorkoutSummaryView(workout: workout)
                } label: {
                  HStack(spacing: HeliosTokens.space(3)) {
                    Image(systemName: "dumbbell")
                      .foregroundStyle(theme.palette.data.training.color)
                      .frame(width: 40, height: 40)
                      .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                          .fill(theme.palette.data.training.color.opacity(0.14))
                      )
                      .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                      Text(workout.name).heliosFont(.bodyStrong)
                        .fixedSize(horizontal: false, vertical: true)
                      Text(
                        "\(workout.startedAt.formatted(.dateTime.month().day())) · \(workout.completedSets.count) sets · \(volume(workout)) volume"
                      )
                      .heliosFont(.caption)
                      .foregroundStyle(theme.palette.text.secondary.color)
                      .fixedSize(horizontal: false, vertical: true)
                    }
                  }
                  .frame(minHeight: 48, alignment: .leading)
                  .glassCard(level: .base, cornerRadius: 22, padding: HeliosTokens.space(3))
                }
                .listRowInsets(trainCardInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
              }
            }
          } header: {
            Text("History")
              .textCase(nil)
              .heliosFont(.section)
              .foregroundStyle(theme.palette.text.primary.color)
          }
        }
      }
      .contentMargins(.top, 0, for: .scrollContent)
      .listSectionSpacing(12)
      .caliberScreen()
      .compactNavigationTitle("Train")
      .profileAvatar()
      .task {
        do { try TrainingExerciseSeeder.seedIfNeeded(in: modelContext) } catch {
          message = "The starter exercise list could not be prepared."
        }
      }
      .navigationDestination(isPresented: $showingNewWorkout) {
        if let newWorkout { ActiveWorkoutView(workout: newWorkout) }
      }
      .alert(
        "Train",
        isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })
      ) {
        Button("OK", role: .cancel) { message = nil }
      } message: {
        Text(message ?? "Please try again.")
      }
    }
  }

  private var trainCardInsets: EdgeInsets {
    EdgeInsets(
      top: HeliosTokens.space(1), leading: HeliosTokens.space(4),
      bottom: HeliosTokens.space(1), trailing: HeliosTokens.space(4))
  }

  /// Look book: the session card names the last workout and lists its exercises, with
  /// "Repeat" filling a new session from what was logged then.
  private func startCard(last: TrainingWorkout?) -> some View {
    VStack(alignment: .leading, spacing: HeliosTokens.space(3)) {
      HStack(spacing: HeliosTokens.space(3)) {
        Image(systemName: "dumbbell")
          .foregroundStyle(theme.palette.data.training.color)
          .frame(width: 40, height: 40)
          .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
              .fill(theme.palette.data.training.color.opacity(0.14))
          )
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          Text(last?.name ?? "Your first session").heliosFont(.section)
            .fixedSize(horizontal: false, vertical: true)
          Text(
            last.map {
              "Last time \($0.startedAt.formatted(.dateTime.weekday(.wide).month().day())) · \($0.completedSets.count) sets"
            } ?? "Add exercises as you go. Each set saves when you tick it."
          )
          .heliosFont(.footnote)
          .foregroundStyle(theme.palette.text.secondary.color)
          .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      if let last {
        VStack(alignment: .leading, spacing: HeliosTokens.space(2)) {
          ForEach(last.sortedExercises) { row in
            HStack(alignment: .firstTextBaseline) {
              Text(row.exercise?.name ?? "Deleted exercise").heliosFont(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
              Text(summary(row)).heliosFont(.footnote)
                .foregroundStyle(theme.palette.text.secondary.color)
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
          }
        }
        Button {
          repeatWorkout(last)
        } label: {
          Label("Repeat \(last.name)", systemImage: "arrow.clockwise")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.heliosPrimary)
        .accessibilityIdentifier("repeatWorkout")
      }
      if last == nil {
        Button(action: startWorkout) {
          Label("Start Workout", systemImage: "plus").frame(maxWidth: .infinity)
        }
        .buttonStyle(.heliosPrimary)
        .accessibilityIdentifier("startWorkout")
      } else {
        Button(action: startWorkout) {
          Label("Empty workout", systemImage: "plus").frame(maxWidth: .infinity)
        }
        .buttonStyle(.heliosSecondary)
        .accessibilityIdentifier("startWorkout")
      }
    }
    .padding(.vertical, HeliosTokens.space(2))
  }

  /// "4 sets · top 200 lb × 6": finished working sets and the heaviest of them.
  private func summary(_ row: TrainingWorkoutExercise) -> String {
    let sets = row.sortedSets.filter { $0.completedAt != nil && !$0.isWarmup }
    guard
      let top = sets.max(by: {
        ($0.weightKilograms, $0.repetitions) < ($1.weightKilograms, $1.repetitions)
      })
    else { return "No sets" }
    let weight = top.enteredWeight.formatted(.number.precision(.fractionLength(0...1)))
    return
      "\(sets.count) \(sets.count == 1 ? "set" : "sets") · top \(weight) \(top.enteredWeightUnitRawValue) × \(top.repetitions)"
  }

  private func repeatWorkout(_ last: TrainingWorkout) {
    do {
      newWorkout = try TrainingWorkoutLogger.repeating(last, in: modelContext)
      showingNewWorkout = true
    } catch {
      message = "The workout could not be started. Your existing data was not changed."
    }
  }

  private func volume(_ workout: TrainingWorkout) -> String {
    let unit = runtime.settings.massUnit
    let value = unit.fromKilograms(workout.volumeKilograms)
    return "\(value.formatted(.number.precision(.fractionLength(0...1)))) \(unit.rawValue)"
  }

  private func startWorkout() {
    do {
      newWorkout = try TrainingWorkoutLogger.start(in: modelContext)
      showingNewWorkout = true
    } catch {
      message = "The workout could not be started. Your existing data was not changed."
    }
  }
}

private struct WorkoutSummaryView: View {
  let workout: TrainingWorkout
  @EnvironmentObject private var runtime: FoundationRuntime
  @Environment(\.modelContext) private var modelContext
  /// Rows with at least one earlier eligible session, so the link never opens empty.
  @State private var comparableRowIDs: Set<UUID> = []

  var body: some View {
    List {
      Group {
        Section("Summary") {
          LabeledContent("Completed sets", value: String(workout.completedSets.count))
          // In the display unit, as on the history row that opened this summary.
          let unit = runtime.settings.massUnit
          LabeledContent(
            "Volume",
            value:
              "\(unit.fromKilograms(workout.volumeKilograms).formatted(.number.precision(.fractionLength(0...1)))) \(unit.rawValue)"
          )
          if let completedAt = workout.completedAt {
            LabeledContent(
              "Duration",
              value: Duration.seconds(completedAt.timeIntervalSince(workout.startedAt)).formatted())
          }
        }
        ForEach(workout.sortedExercises) { row in exerciseSection(row) }
      }
      .listRowBackground(CaliberRowBackground())
    }
    .caliberScreen()
    .navigationTitle(workout.name)
    .toolbar(.visible, for: .navigationBar)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: workout.id) { findComparableRows() }
  }

  // Built in its own function: inline, Xcode 16.4 cannot type-check this list and
  // reports a misleading ChartContentBuilder error (D108).
  @ViewBuilder private func exerciseSection(_ row: TrainingWorkoutExercise) -> some View {
    Section {
      ForEach(row.sortedSets.filter { $0.completedAt != nil }) { set in
        Text(
          "\(set.enteredWeight, format: .number) \(set.enteredWeightUnitRawValue) × \(set.repetitions)"
        )
      }
      if comparableRowIDs.contains(row.id) {
        NavigationLink {
          WorkoutComparisonView(row: row)
        } label: {
          Label("Compare with an earlier session", systemImage: "arrow.left.arrow.right")
        }
        .accessibilityIdentifier("compareWorkoutExercise")
      }
      if WorkoutComparison.isEligible(row) {
        NavigationLink {
          TrainingBlockReviewView(row: row)
        } label: {
          Label("Review Training Block", systemImage: "calendar")
            .frame(minHeight: 48)
        }
        .accessibilityIdentifier("reviewTrainingBlock")
      }
    } header: {
      Text(row.exercise?.name ?? "Deleted exercise")
    }
  }

  /// Read-only. A failed lookup only hides the optional link; the summary is unchanged.
  private func findComparableRows() {
    comparableRowIDs = Set(
      workout.sortedExercises
        .filter { row in
          let earlier = try? WorkoutComparison.earlierSessions(for: row, in: modelContext)
          return !(earlier ?? []).isEmpty
        }
        .map(\.id))
  }
}
