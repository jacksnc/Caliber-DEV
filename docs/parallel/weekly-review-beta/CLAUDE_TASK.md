
<!-- beta-training-block dispatched 2026-11-29T14:33:31-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: weekly-review-beta    Slug: beta-training-block
- Worktree: /private/tmp/Caliber-claude-beta-training-block
- Branch: claude/beta-training-block  (seed c402c757b7f70efb138f56ba8f1a21b591a5810e)
- Owned paths (edit nothing else):
  - Caliber (DEV)/Views/Train/TrainingBlockReviewView.swift
  - Caliber (DEV)/Services/TrainingBlockReview.swift
  - Caliber (DEV)Tests/TrainingBlockReviewTests.swift
- Handoff file you must write and commit: docs/parallel/weekly-review-beta/CLAUDE_HANDOFF.md
- Mode: Implement the task inside your owned paths.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Implement a small app-native Training Block Review for the owner-approved Caliber beta. Own only the three Swift files declared in the start command and the standard handoff. Base the experience on `WorkoutComparison.swift`, `WorkoutComparisonView.swift`, and `TrainHomeView.swift`. Do not edit them. Codex will add a link next to Compare Sessions in finished workout detail.

Expose `TrainingBlockReviewView(row: TrainingWorkoutExercise)`. The selected eligible historical weight-and-reps exercise and gym are the context, with the workout date as the end of the block. Let a user choose last four or eight calendar weeks including that date. Show finished eligible same-lift, same-gym sessions inside exactly that date range, in descending session order, preserving completed working sets and legacy weight-and-reps rules. Reuse callers' existing WorkoutComparison helpers where possible. Show observed sets, weight unit and dated diary coverage with a drilldown showing the source sets and dated meal rows or their names, preserving the app's existing number-free and high contrast conventions. Clear explicit empty and failure handling. No causal analysis, inferred intake or goals, or changes to training math. Do not add a persisted block or note editor in this small pilot. Make compact/large text layouts scroll and label accessibility actions.
Codex will expose `FoundationRuntime.diaryReview(on: Date, calendar: Calendar) -> DiaryDayReview?`; the cases are `.partial`, `.finished`, and nil. Your source may reference this before integration. An empty day takes precedence and any logged day without a mark is unreviewed. Missing food references should be identified where useful. Compare food only on the local day the session started using existing helpers and label when multiple workouts share one date. No automatic saving, history edits, services or network.
Add focused tests (date windows, matching and repeats/empty handling, as appropriate to the new logic) and run Foundation and scoped Swift lint. Lead owns xcodebuild and all simulator jobs. Source only; no external messages or paid providers and no edits outside ownership.
