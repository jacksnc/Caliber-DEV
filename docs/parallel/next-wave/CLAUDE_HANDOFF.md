# Claude handoff — next-wave/next-wave-ideas — 2026-11-28

- Seed: 9b22484   Branch: claude/next-wave-ideas   Head: see the commit that adds this file
- Status: done (read-only product discovery; this file is the only change)

## What I read (four rounds, source inspection only)
`docs/parallel/lifter-workflows/SESSION.md`, `docs/AI_HANDOFF.md` (top),
`docs/parallel/next-wave/README.md`, `docs/BACKLOG.md` (grep for plan, copy,
offline and session rows), `Models/TrainingDayPlan.swift`, the outline of
`Services/WorkoutComparison.swift`, and the `b1be66b` additions to
`DECISIONS.md` and `HOW_WE_CALCULATE.md`. I did not read
`feature-discovery/PRODUCT_DISCOVERY.md` because it is not in this checkout.
Market claims belong to Codex. Nothing below is market-verified.

## Three workflows (ranked)

### 1. "Eat like my last Squat day": copy food keyed to workout history (recommended)
- **Job:** "I trained this lift at this gym before. Give me what I logged that day so I can review it and log it again."
- **Flow:** A completed or in-progress workout opens the Compare screen. On the earlier session's dated diary view, a **Copy this day's food to [date]** action sends those entries through the existing reviewed day/meal copy. Each item keeps its saved portion and can be edited or skipped before saving.
- **Why it is different:** Copy yesterday copies by the calendar. This copies by training context, using the exercise-ID, gym and local-date join already built in `WorkoutComparison.earlierSessions` / `day(of:)`. It gives the lift comparison a reason to come back every session, not only once.
- **Overlap:** FUEL-01 reviewed day/meal copy (implemented) and the lift comparison (shipped). The new part is only the source-date selection.
- **Uncertain:** I did not confirm that the existing copy-review entry point accepts an arbitrary source date and a target date. Verify that before you size it. Restaurant entries copied from a menu that has since changed should probably go through the saved-order change review. Confirm how copy handles them today.
- **Guardrails:** Copy the logged records only. The copy says nothing about why that session went well or poorly ("Copied from Tue Nov 17 · 5 entries", not "fuel that worked").

### 2. Planned meals inside a day plan, with a planned-vs-logged check-off
- **Job:** "On lifting days I eat roughly the same four things. Let me lay them out once and tick them off."
- **Flow:** A lifting or rest preset can hold an ordered list of saved meals, My Foods or saved restaurant orders. The pinned date copy shows each one as *planned*. **Log as planned** opens the normal review with the saved portion. Unchecked items stay planned and are never counted. Fuel shows planned and logged totals side by side, which extends the existing plan comparison.
- **Overlap:** FUEL-05 "planned vs eaten" (partial-prototype) and FUEL-27 meal planner (Later). It builds on `TrainingDayPlan`, which today stores macro numbers only.
- **Uncertain:** This needs a new SwiftData relation or model and a migration (`MIGRATIONS.md`). Ownership between the template and the pinned copy has to follow the existing rule that other dates keep their copies. It is larger than #1.
- **Guardrails:** Planned items never enter diary totals, streaks or widgets until logged, the same separation `DECISIONS.md` already sets for day plans. There is no "you should eat" nudge.

### 3. Log between sets, offline: a quick-log shelf in the active workout
- **Job:** "Mid-session I drink my shake. Let me log it from the workout screen without leaving the workout, even with no signal."
- **Flow:** An active workout shows a small shelf with the favorites, recents and (if #2 ships) the day's planned items. One tap opens the reviewed portion sheet over the workout. The workout timer and set state are unchanged. A local "Saved on this device" receipt confirms the log.
- **Overlap:** FUEL-01 recents and favorites. The app is local-first today and hosted sync is not active (BACKLOG PLAT-03), so offline logging should already work. The value is in removing the context switch and hardening the app before the sync cutover. It does not fix a known bug.
- **Uncertain:** I did not inspect the active-workout view or how it would host a sheet. Ranked last because the gain over the current Diary Add path is unproven.

## Recommended first slice
Workflow #1, minimal: one **Copy this day's food** button on the earlier session's dated diary view in `WorkoutComparisonView`. It routes to the existing reviewed copy, with the target set to the current workout's local date. There is no new model, no migration and no new calculation. The copy reuses `WorkoutComparison.day(of:)` and the existing copy-review.
- Tests to add: the source date comes from the earlier session's local start date across a midnight or timezone edge. An empty earlier diary shows the existing "missing diary data" state and no copy action. Skipped items are not inserted. A failed save rolls back, using the same pattern as `TrainingDayPlanEditor.save`.

## Behavior-based beta test
- **Setup:** 5–8 TestFlight lifters who already log food and complete at least two workouts a week. They get no tutorial beyond the release note line.
- **Measure (local, opt-in counts only, no log contents):** copy actions started from Compare. The share of those completed, not abandoned. The share of copied items saved unedited, edited or skipped. Repeat use on separate lifting days.
- **Success:** At least half the testers complete a Compare copy on two or more different lifting days within 14 days. The median copy keeps at least 60% of items, which shows the source day was relevant.
- **Failure signal:** Copy is started but mostly abandoned, or most items get skipped. Either means the training context is not a useful key, so fall back to #2.
- **Instrumentation caveat:** If no local event counter exists, run it as a moderated task instead ("Log today's food the way you did on your last bench day") and observe the path testers choose without prompting.

## Checks
- Source inspection only. No build, lint or tests were needed for a docs-only handoff.
- UNTESTED: `xcodebuild`, simulator, `scripts/test_ios.py` (excluded by the task), and any market or usage evidence (owned by Codex).

## Decisions and open questions
- Before sizing #1: does the FUEL-01 copy review accept an arbitrary source date and a target date?
- Before #3: does a local, privacy-safe event counter exist for the beta metrics?

## Findings outside my paths
- `docs/parallel/feature-discovery/PRODUCT_DISCOVERY.md` is linked from `AI_HANDOFF.md` but is not in this checkout at the seed. It may be missing from the branch, or this sparse worktree may have left it out. Suggested owner: lead.
