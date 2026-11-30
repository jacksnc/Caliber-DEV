
<!-- lifter-workout-comparison dispatched 2026-11-28T22:16:25-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: lifter-workflows    Slug: lifter-workout-comparison
- Worktree: /private/tmp/Caliber-claude-lifter-workout-comparison
- Branch: claude/lifter-workout-comparison  (seed 91b290c70d06bca684e9d810f3bfa6c6ab47a8ce)
- Owned paths (edit nothing else):
  - Caliber (DEV)/Views/Train/TrainHomeView.swift
  - Caliber (DEV)/Views/Train/WorkoutComparisonView.swift
  - Caliber (DEV)/Services/WorkoutComparison.swift
  - Caliber (DEV)Tests/WorkoutComparisonTests.swift
- Handoff file you must write and commit: docs/parallel/lifter-workflows/CLAUDE_HANDOFF.md
- Mode: Implement the task inside your owned paths.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Implement feature 2 in docs/parallel/feature-discovery/PRODUCT_DISCOVERY.md in owned Swift files only. Entry point: completed WorkoutSummaryView in TrainHomeView, offer comparison for eligible rows. Compare completed working sets of the same stable exercise ID and same gym (including nil scope) and weight-and-reps metric. Default to most recent earlier eligible workout and let user pick another earlier eligible workout. Exclude active, overlapping/future, incompatible metric, warm-up, non-working, invalid sets; respect legacy weight/reps metric rules in TrainingWorkoutHistory. Units via runtime.settings.massUnit using existing stored kilograms. Show dated sections with working set readings and saved daily calories/macros via MacroCalculator of that local date; no causal claims or meal timing assumption. Display no food logged distinctly from zero/partial data. Provide a drill-down to dated source food rows as a read-only destination within Train (do not edit DiaryView or RootTabView). Hide all nutrition numbers and diary routes under runtime.settings.hideNumbers; preserve existing Train behavior. No persistence or schema changes. Add focused Swift Testing cases for eligibility and date/data semantics if needed. Caliber app/test files use Xcode synchronized root groups. Checkout is sparse to avoid a Git mmap error, no Xcode needed. Run whatever scoped checks are available, then commit just owned changes and your handoff. Keep feature clear, simple, and testable.


<!-- lifter-restaurant-orders dispatched 2026-11-28T22:17:05-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: lifter-workflows    Slug: lifter-restaurant-orders
- Worktree: /private/tmp/Caliber-claude-lifter-restaurant-orders
- Branch: claude/lifter-restaurant-orders  (seed f0001a3af7061b189c65e98c70186f65fe1ceab5)
- Owned paths (edit nothing else):
  - Caliber (DEV)/Models/SavedRestaurantOrder.swift
  - Caliber (DEV)/ViewModels/BuildYourOwnViewModel.swift
  - Caliber (DEV)/Views/Restaurants/BuildYourOwnView.swift
  - Caliber (DEV)/Views/MyMeals/MyMealsView.swift
  - Caliber (DEV)Tests/SavedRestaurantOrderTests.swift
- Handoff file you must write and commit: docs/parallel/lifter-workflows/CLAUDE_HANDOFF.md
- Mode: Implement the task inside your owned paths.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Implement feature 3 of docs/parallel/feature-discovery/PRODUCT_DISCOVERY.md in the owned Swift files only. Use a NEW @Model SavedRestaurantOrder (not a SavedMeal recipe); Codex registers that class in the app's shared Schema and owns migration docs. Keep data local. Save a friendly name plus stable template/option IDs, supported double flags, quantity, and explicit per-item nutrition edits if any. Existing builder is the UI path; Save as an order never logs food, restore/review from a Saved restaurant orders section in My Meals, make swaps and log separately, allow re-saving edits and removing an order without touching historical logs. Preserve both meal destination and selected date supplied by My Meals, locale-safe amounts and no inferred nutrition. On menu revision (names/macros/options changed) prompt to review; removed/invalid selections should leave a clear path to replacement; do not silently reuse stale custom overrides. Use one explicit new parameter for restoring an order, preserve all existing entry points. Any edits to existing order before save should remain a transient draft. Unit tests for round trip, missing options, menu revision, and doubling constraints as applicable. No new menu imports. Codex will add the shared PortionImpactSection(portion: MacroTotals?, date: Date) to BuildYourOwnView AFTER integration, so do not reference it. Commit only owned files plus the custom handoff. No Xcode or simulator on this sparse worktree. Use docs/parallel/lifter-workflows/CLAUDE_RESTAURANT_HANDOFF.md for any supplementary discussion ONLY if positively supported by the skill; default CLAUDE_HANDOFF.md path will be renamed by Codex during integration, as the Train task writes its own from a separate seed.
