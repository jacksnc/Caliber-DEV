# Claude handoff — weekly-review-beta/beta-training-block — 2026-11-29

- Seed: c402c75   Branch: claude/beta-training-block   Head: see `git log -1` (source commit 6a8f098, then this handoff)
- Status: done (source only; compile and UI unverified, see UNTESTED)

## Changed
- `Caliber (DEV)/Services/TrainingBlockReview.swift` (new): read-only `@MainActor enum TrainingBlockReview` with value types `TrainingBlockLength` (4/8 weeks), `TrainingBlockWindow`, `TrainingBlockDiaryMark`, `TrainingBlockDiaryCoverage`, `TrainingBlockFoodRow`, `TrainingBlockDiaryDay` and `TrainingBlockSession`.
  - `window(ending:length:calendar:)`: the 28 or 56 local calendar days ending on (and including) the selected workout's local start date, `[start, end)` at local midnights by calendar arithmetic (DST-safe). `window(for:)` is nil when `WorkoutComparison.isEligible(row)` is false.
  - `sessions(for:length:calendar:in:)`: fetches workouts whose `startedAt` is in the window, keeps finished ones with the same `gymID` (nil is its own scope), joins every row of the same stable exercise ID through `WorkoutComparison.workingSets` (completed working sets, legacy unsnapshotted sets read as weight × reps), drops sessions with no such set. Newest first by start, then completion, then ID. Marks the selected workout and counts `workoutsOnDay` = finished workouts of any lift or gym that started on that local date.
  - `coverage(entryCount:mark:)`: empty wins over any mark; logged with no mark is `.unreviewed`; otherwise `.partial` / `.finished`.
  - `diaryDay(on:mark:calendar:in:)`: rows from `WorkoutComparison.entries` (local start date, meal-slot order) mapped to names only; a nil name flags a deleted food. `days(of:)` dedupes session dates.
- `Caliber (DEV)/Views/Train/TrainingBlockReviewView.swift` (new): `TrainingBlockReviewView(row:)` and `TrainingBlockSessionDetailView`.
  - List: explanation (no causal claim), Block section (length picker — segmented, menu at accessibility sizes; date range; weight unit), Sessions newest first (date, "This workout" tag, workout name, "N working sets: 80 kg × 5, …" in `settings.massUnit`, coverage label with symbol + words, shared-date note when `workoutsOnDay > 1`), and a "Diary on session dates" count of dates per coverage state.
  - Drilldown: source sets (`Set n` with full VoiceOver label), diary coverage, shared-date note, meal-slot sections of food names with "Deleted food" rows called out. When Hide Calories and Weight is off and rows exist, a link to the existing `WorkoutComparisonFoodDayView(day:, allowsReuse: false)` for amounts.
  - No food totals or amounts on these screens, so they are number-free for nutrition in both modes. Explicit loading, load-failure ("Nothing was changed"), ineligible and empty messages. All text wraps (`fixedSize(horizontal: false, vertical: true)`) inside a scrolling `List`. Accessibility identifiers: `trainingBlockLength`, `trainingBlockDates`, `trainingBlockEmpty`, `trainingBlockSession`, `trainingBlockSelectedSession`, `trainingBlockDiaryCoverage`, `trainingBlockFoodDetails`; links and picker have hints.
  - Reads the review mark with `runtime.diaryReview(on:calendar:)` and an exhaustive switch over `.partial`, `.finished` and `nil`. **This does not compile until Codex's `FoundationRuntime.diaryReview` / `DiaryDayReview` land.** Only `TrainingBlockReviewView.mark(on:)` references it; the service and tests do not.
- `Caliber (DEV)Tests/TrainingBlockReviewTests.swift` (new): 13 Swift Testing tests (America/New_York, DST inside the blocks) covering 4/8-week windows and local-midnight boundaries, ineligible rows (active, warm-up only, deleted exercise), in-block matching and newest-first order (including a later same-day session, excluding the day after and the day before the block), gym/lift/active/metric exclusions, nil gym scope, working-set and legacy rules, repeated rows of one lift in one workout, shared-date counts, a late workout belonging to its start date, coverage precedence, and diary rows with a deleted food.

## Checks
- `python3 scripts/lint_foundation.py`: PASS (exit 0, no output; my new files are not on its list).
- `python3 scripts/lint_dynamic_type.py --strict` on both new app sources: PASS (2 files, 0 errors, 0 warnings).
- Lines over 100 characters: none, except long string literals inside `Text(`/`return` on their own lines, as in `WorkoutComparisonView`.
- UNTESTED: scoped `xcrun swift-format lint --strict` on the three new files. The sandbox refused `xcrun` directly. I did not route it through another wrapper. Please run it, and add the files to `scripts/lint_foundation.py` if you want them in strict scope.
- UNTESTED: compile, unit tests (`TrainingBlockReviewTests`), `xcodebuild`, simulator, `scripts/test_ios.py` and compact/large text layout. Not run, per the task.

## Decisions and open questions
- "Four or eight calendar weeks including that date" is taken as 28/56 local calendar days ending on the workout's local start date, not weeks aligned to `settings.weekStart`. If you want week-start alignment, change only `TrainingBlockReview.window(ending:…)`.
- Unlike `earlierSessions`, the block includes every finished session that started inside the date range, including ones later on the selected date and ones that overlap it. The view labels the opened workout "This workout".
- `workoutsOnDay` counts all finished workouts on the date (any lift or gym) because they all share that diary date. Active workouts are not counted.
- Sessions are dated, and their diary looked up, by local start date (`WorkoutComparison.day(of:)`). Sort order is by start, not by completion as `earlierSessions` does.
- Food names are shown even while Hide Calories and Weight is on, since names carry no numbers. Lift weights are shown in both modes, as in `WorkoutComparisonView`. The amounts drilldown is offered only when numbers are visible.
- Review marks are read when the screen loads (on appear and on length or time zone change), not observed live. If `diaryReview` is published, a live mapping in the view is a small follow-up.
- No persisted block, notes, saving, network or history edits.

## Findings outside my paths
- None. Codex owns the entry link next to "Compare with an earlier session" in `TrainHomeView.WorkoutSummaryView.exerciseSection`. The row passed should be the same eligible `TrainingWorkoutExercise`; `WorkoutComparison.isEligible(row)` is enough to gate it, because the block always contains the selected session.
