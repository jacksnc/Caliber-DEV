# Claude handoff — lifter-workflows/lifter-workout-comparison — 2026-11-28

- Seed: 91b290c   Branch: claude/lifter-workout-comparison   Head: see `git log -1` (the commit that adds this file)
- Status: done (code written; nothing compiled, see UNTESTED)

## Changed
- `Caliber (DEV)/Services/WorkoutComparison.swift` (new): read-only `@MainActor enum WorkoutComparison`.
  - `workingSets(in:)`: completed sets with `kind == .working`, set metric `weightAndReps` (a nil snapshot counts as weight × reps, the same legacy rule as `TrainingWorkoutHistory`), `repetitions > 0`, finite weight ≥ 0. Reads the stored `weightKilograms`.
  - `isEligible(_:)`: the row's workout is finished, the exercise still exists, `row.metric == .weightAndReps`, and the row has ≥ 1 working set.
  - `earlierSessions(for:in:)`: other workouts with the same stable exercise ID and the same `gymID` (nil is its own scope), `completedAt <= current.startedAt` (this excludes active, overlapping and future workouts), with ≥ 1 working set. Sorted most recent first with the same tie-break as `TrainingWorkoutHistory`. The first one is the default.
  - `day(of:calendar:)`: the local start of day of the workout's **start** (a session that runs past midnight belongs to the day it started).
  - `entries(on:calendar:in:)`: diary rows in `[startOfDay, +1 day)` in meal-slot order. This is not meal-time order.
  - `food(for:)`: `.noFoodLogged` when there are no rows; otherwise `.logged(entryCount, entriesWithoutFood, totals)` through `MacroCalculator.totals`. Zero-calorie days and partial days (entries whose food was deleted) stay distinct from "No food logged".
- `Caliber (DEV)/Views/Train/WorkoutComparisonView.swift` (new):
  - `WorkoutComparisonView(row:)` shows "This workout" and "Earlier session" sections: date, workout name, "Set n: 185 lb × 6" in `runtime.settings.massUnit`, then "Daily food logged" (entry count, energy via `CaliberEnergyDisplay` in `settings.energyUnit`, protein/carbs/fat in g, and a partial-totals note) or "No food logged".
  - A menu `Picker` lists every earlier eligible session.
  - The explanation line says food isn't tied to a meal time and doesn't show cause.
  - `WorkoutComparisonFoodDayView(day:)` is a read-only list of that date's diary rows grouped by meal slot, pushed inside Train's NavigationStack.
  - When `hideNumbers` is on, neither view fetches or shows food, and the diary link is not rendered. Sets still show, because Train already shows lifts in that mode.
- `Caliber (DEV)/Views/Train/TrainHomeView.swift`: `WorkoutSummaryView` now has `@Environment(\.modelContext)` and a `.task` that finds rows with an earlier eligible session. Those rows get a "Compare with an earlier session" link (`compareWorkoutExercise`). Nothing else changed. The lookup is read-only, and a failure only hides the link.
- `Caliber (DEV)Tests/WorkoutComparisonTests.swift` (new): 9 Swift Testing cases covering:
  - the default ordering
  - active, overlapping, future and other-gym exclusion
  - nil-gym scope
  - set filtering: legacy warm-up, kind warm-up, topSet, 0 reps, incomplete, negative weight, duration snapshot, legacy nil snapshot
  - skipping a workout that has only warm-ups
  - other exercises
  - ineligible rows: active, duration metric, warm-ups only, deleted exercise
  - local-date boundaries (23:59 / 00:00 / workout across midnight, America/New_York calendar)
  - no food vs zero-calorie vs partial (orphan entry) days

No persistence, schema, DiaryView or RootTabView changes.

## Checks
- UNTESTED: `xcodebuild` / `scripts/test_ios.py` / simulator, as the task required. The new test file has **not been compiled or run**.
- UNTESTED: `xcrun swiftc -parse` on the four files. The sandbox refused it with a permission denial.
- UNTESTED: `python3 scripts/lint_foundation.py`. `scripts/` is not in this sparse checkout, and python execution was also refused.
- Manual review only: no line is over 100 columns except long string literals, which match the existing TrainHomeView style.

## Decisions and open questions
- **"Working set" = `kind == .working` exactly.** topSet, backoff, drop, failure, AMRAP, cluster, rest-pause, myo-rep and custom are excluded, following the brief's "non-working" wording. The current UI only writes warm-up vs working, so today this only affects imported rows. If the lead wants every non-warm-up kind included, change the one guard in `workingSets(in:)` and the topSet expectation in `onlyCompletedValidWorkingWeightAndRepsSetsCount`.
- Weight 0 with reps > 0 is accepted (for example an empty-bar entry). Negative or non-finite weight is rejected.
- Earlier rows are matched on the **set** metric snapshot, as `TrainingWorkoutHistory.previousSets` does, not the earlier row's metric. The current row must be `row.metric == .weightAndReps`.
- The entry link appears only when at least one earlier session exists, so the comparison never opens empty. The comparison view still has an empty state.
- The link stays visible under `hideNumbers`, because sets are not nutrition. The comparison then shows sets only, with a one-line note that food is hidden.
- If both workouts fall on the same local date, both sections show the same day's food. That is correct but may look odd; this is a beta question.
- The new files rely on the Xcode synchronized root groups, so no pbxproj edit should be needed. The lead should confirm in the Xcode build.

## Findings outside my paths
- None.
