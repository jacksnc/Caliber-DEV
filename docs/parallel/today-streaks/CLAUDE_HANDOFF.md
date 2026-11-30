# Claude handoff — today-streaks/today-streaks-review — 2026-11-19

- Seed: e0dd59b   Branch: claude/today-streaks-review   Head: (this commit)
- Status: done (read-only review; findings are from reading the code, not from running it)

Reviewed `Packages/CaliberFoundation/Sources/CaliberCore/NutritionStreaks.swift` and
`Packages/CaliberFoundation/Tests/CaliberCoreTests/NutritionStreaksTests.swift` at the seed,
against `MacroMix.swift`, `EnergyTargetCalculator.swift`, `docs/HOW_WE_CALCULATE.md`,
`docs/MASTER_BUILD_BRIEF.md` §11.7, `docs/REQUIREMENTS.md` (AC-VZ-F7, AC-BODY-07) and
`docs/COMPLIANCE.md` 11.7.

## Changed
- docs/parallel/today-streaks/CLAUDE_HANDOFF.md: this review. No source or test edits.

## Checks
- UNTESTED: `swift test --package-path Packages/CaliberFoundation --filter NutritionStreaksTests`.
  The sandbox refused it (needs approval, none available).
- UNTESTED: `python3 scripts/lint_foundation.py`. The sandbox refused it.
- UNTESTED: an ad-hoc Swift probe of `Calendar` stepping across a midnight DST transition.
  The sandbox refused it, so finding 1 comes from reading the code and how Foundation
  handles skipped local times. It needs the test proposed below before anyone relies on it.
- UNTESTED by design: xcodebuild, simulator, `scripts/test_ios.py`.

## Findings, most severe first

### 1. Stepping back a day is not normalized to start of day, so runs break where DST starts at midnight (bug)
`run(starting:)` (line 118), `yesterday` (line 64) and `recentDays` (line 66) use
`calendar.date(byAdding: .day, value: -1, to: day)` and use the result as a key into
`days`. The keys come from `calendar.startOfDay(for:)`. Where DST starts at local
midnight (America/Havana, Asia/Beirut, America/Santiago in tzdata), the transition day
starts at 01:00. Going back one day from that 01:00 gives 01:00 on the previous day, but
that day's key is 00:00. The dictionary lookup misses, so:
- `loggingDays` and `macroGoalDays` stop at the transition day.
- If today is the transition day, `yesterday` and `recentDays` miss. The macro streak
  shows 0, and the low-intake pause cannot fire, so the safety gate fails open.
Once a run has stepped onto a 01:00 date, later steps stay at 01:00 and keep missing.
The NY test cannot catch this because NY changes at 02:00, so midnight still exists.
- **Fix:** wrap every stepped date in `calendar.startOfDay(for:)`, or key and step by
  `DateComponents(year:month:day:)` or a day ordinal. Do the same for `yesterday` and
  `recentDays`.
- **Test:** use `TimeZone(identifier: "America/Havana")`. 2026-03-08 should start at
  01:00; check with `nextDaylightSavingTimeTransition`. Log noon entries on 03-06, 03-07
  and 03-08 and set now = 03-08 12:00. Expect `loggingDays == 3`, `macroGoalDays == 2`,
  and a pause when 03-06 and 03-07 are both below 1,200 kcal. Add a variant with
  now = 03-09.

### 2. A day with an invalid entry can still earn "within goals" (fails open)
Line 58 drops an invalid entry (NaN, negative or infinite) and keeps adding up the valid
entries for that day. So a day with one usable entry and one broken entry is judged on
partial totals and can show `.withinGoals` or extend `macroGoalDays`. The same partial
total also feeds the low-intake check. There it fails safe, because missing calories
only lower the total.
HOW_WE_CALCULATE says the score needs "usable logged macros". A day you cannot fully
read should not count as within goals.
- **Fix:** record which days have an invalid entry. Those days stay `.logged`/`.noLog` for
  logging but cannot be within goals.
- **Test:** on one day, log a valid on-goal entry plus a NaN-macro entry. Expect
  `.logged`, not `.withinGoals`.

### 3. While paused, the streak counts are still published (fail-safe API gap)
`hidesStreaks` only suppresses `.withinGoals` inside `status(on:)`. `loggingDays` and
`macroGoalDays` are still filled in and public, so any SwiftUI caller that forgets to
check `hidesStreaks` shows streaks to a user flagged at risk (brief §11.7, AC-BODY-07).
- **Fix:** when `hidesStreaks` is true, make both counts `nil` (or `0`), or put them
  behind an optional `visible` value. Add `#expect(result.loggingDays == ...)` or `nil`
  assertions in `repeatedLowCompletedLogsPauseStreakPresentation`.

### 4. The pause uses the 1,200 kcal floor for everyone (policy, needs an owner or clinician decision)
Line 65 hard-codes `EnergyEquationCoefficient.minusOneHundredSixtyOne.calorieFloor`
(1,200). Users whose saved coefficient is `.plusFive` have a 1,500 kcal product floor in
the brief. For them, two days at 1,300 kcal, or a 1,400 kcal goal, never pause streaks.
- **Fix:** pass the user's floor (from their saved coefficient) into `init`. Use 1,200
  only when it is unknown. COMPLIANCE 11.7 notes that clinical sign-off on these
  thresholds is still pending.

### 5. Inclusive ±10% uses a different formula from Today's projection and has no float tolerance
Streaks compare against `goal ± goal * 0.10` (lines 105–107). `MacroMix` uses
`goals * 0.9` and `goals * 1.1` (lines 69, 85–86). The two formulas can round to
different doubles, so Today's "on track" and the strip's "within goals" may disagree at
an endpoint.
Separately, a day's total is a sum of several portion-scaled doubles. A total the user
reads as exactly 110 g can come out 1 ulp above the bound, the same way 0.1 + 0.2
exceeds 0.3, and lose an inclusive endpoint.
- **Fix:** add one shared `MacroNutrient`/`MacroGrams` helper for "within 10%
  inclusive", used by both `MacroMix` and the streaks. Give it a small tolerance, or
  round totals to 0.01 g before comparing.
- **Test:** a multi-entry day whose decimal sum is exactly the upper bound, and a value
  just below the lower bound (for example 89.99 g protein). Only the just-above-upper
  case (110.01) is covered now.

### 6. A goal change rewrites history and lifts the pause at once (documentation gap, confirm the policy)
Past days are re-judged against the macro goals passed in now (lines 85–88). Saving new
goals can retroactively create or erase a whole `macroGoalDays` run. Likewise,
`hidesStreaks` from a very low `calorieGoal` (line 76) lifts the moment the goal is
raised.
The "current goals" policy is what the task asked for, and Diary already compares other
dates with current goals. But AC-VZ-F7 asks for an *explicit* historic-target policy, and
HOW_WE_CALCULATE has no streak section.
- **Fix:** document in HOW_WE_CALCULATE that streak days are judged against current
  saved goals and that the pause looks at the last two completed days.
- **Test:** the same logs with two different `goals` give different `macroGoalDays`.

### 7. Test gaps that matter for this feature
- A `calorieGoal` below 1,200 (for example 1,000) hiding streaks has no test at all.
  Boundaries 1,200 (not hidden) and 1,199.9 (hidden) are untested too.
- Pause edge cases are untested: a low day 2 days ago with an unlogged yesterday (no
  pause), and exactly 1,200 kcal days (not low).
- Every log is at local noon, so the comment on test lines 10–11 about UTC evening is not
  actually exercised. Add a log at 21:00 local, which is the next UTC day, and one at
  00:00 and 23:59:59 local, to prove local-day bucketing.
- The fall-back transition (2026-11-01 NY, 25-hour day) and the midnight-DST zone from
  finding 1 are untested.
- Untested: `goals: nil` (separate from invalid goals), `status(on:includesGoalStatus: false)`,
  and `hidesStreaks == false` in the invalid-log test.

## Verified by reading (asked by the lead)
- **Today exclusion is correct apart from finding 1.**
  - `macroGoalDays` always starts at `yesterday`.
  - The low-intake pause looks only at offsets −1 and −2.
  - `loggingDays` includes today only when today has a valid entry; otherwise it starts
    at yesterday, so an unlogged today does not break the run.
  - `status(on: today)` can still be `.withinGoals` for a partial today, as intended by
    the comment on line 84.
  - At now = 00:00, the day that just ended counts as completed (the midnight test covers
    this).
- **DST outside midnight-transition zones:** `startOfDay` and `byAdding: .day` handle 23-
  and 25-hour days correctly in NY. The midnight test does step from 03-09 back across the
  03-08 spring-forward day.
- **Invalid or no entries:** a day with only invalid entries is `.noLog`. Zero-kcal entries
  count as logged and as low intake (a water-only day counts toward the pause).
  Non-positive or non-finite goals give `macroGoalDays == nil`.
- **Independent streaks:** the logging and macro runs are computed separately. A day that
  misses the macro range does not break the logging run (the `edited` test covers this).

## Decisions and open questions
- For the owner: should the pause floor follow each user's saved coefficient (finding 4)?
- For the owner: should it also cover the other §11.7 risk signals (rapid-loss goals,
  repeated floor overrides), or catch non-consecutive low days within a window, rather
  than only two consecutive low days?

## Findings outside my paths
- None beyond the above. Every fix belongs to Codex's integration of the two seed files
  and HOW_WE_CALCULATE.
