# Claude handoff — feature-discovery/feature-discovery-review — 2026-11-28

- Seed: 5e0b1f9   Branch: claude/feature-discovery-review
- Status: done (read-only source review; no market or demand claims)

Sources read: AGENTS.md, top of AI_HANDOFF.md, batch README, BACKLOG rows
(FUEL-01/05/13/21/23, VZ-F14/F18), `Models/DiaryEntry.swift`, `SavedMeal.swift`,
`TrainingWorkout.swift`, `Enums.swift` (MealType), and file-level greps of the
app and docs. I did not read Today card code in depth.

## Ranked proposals (lifters who already track macros)

### 1. Training-day fuel plan with a plain "how did the day go" readout (FUEL-21 + VZ-F14)
Fictional example: Sam lifts Mon/Wed/Fri. Sam sets 2,900 kcal / 320 g carbs on
lifting days and 2,500 / 230 on rest days. Today shows the target for the day
based on whether a workout is logged. Progress shows paired bars of average
intake by day type next to the bodyweight trend.
- **Already exists:** daily macro targets and ±10% goal streaks on Today;
  `TrainingWorkout` with `startedAt`/`completedAt`; bodyweight captured on sets.
  The brief has FUEL-21 (day types) and VZ-F14; BACKLOG marks VZ-F14
  not-implemented, and a grep of app source found no training/rest-day concept.
- **Source constraint:** the streak work uses ±10% of the *current* protein,
  carb and fat targets (AI_HANDOFF, Today streaks). Per-day targets need a
  per-date target resolver, and past days must keep the target they had then.
  Otherwise changing a plan rewrites old streak results.
- **Smallest first slice:** one alternate calorie/carb target applied to days
  with a completed workout (no schedule, cycling presets or flex budget), plus a
  read-only Progress comparison of intake on lifting vs non-lifting days.
  Validate: do testers set the second target, keep it 3+ weeks, open the
  comparison.
- **Weak-differentiator risk:** day-type targets are a familiar idea. The value
  would be the native link to actually logged workouts, not the idea itself.

### 2. Peri-workout meal window (VZ-F18)
Fictional example: Priya trains at 6 pm. After the session, Caliber shows
protein and carbs she ate in the 3 hours before start and 2 hours after, and
offers her saved "Rice + chicken" meal for one-tap logging.
- **Already exists:** workout start/finish times; saved meals with one-tap
  logging; copy day/meal flows (FUEL-01 partial). BACKLOG lists VZ-F18 as Later.
- **Source constraint:** `DiaryEntry` has `date` and a four-value `mealType`
  (breakfast, lunch, dinner, snack) with no separate eaten-at field. I did not
  verify whether `date` carries a real clock time in the add flow, and a slot is
  not a time. BACKLOG also lists custom meal-slot times as still open. Confirm
  before building; never infer timing from the slot.
- **Smallest first slice:** an optional "eaten at" time on food review, and a
  post-workout summary using only entries with a real time (others shown as "no
  time"). Validate: share of entries given a time, and whether testers use the
  summary.
- **Weak-differentiator risk:** evidence for strict timing is debatable and the
  numbers are easy to over-read; it needs care with number-free mode.

### 3. "Fits my remaining macros" suggestions from the user's own saved meals
Fictional example: at 7 pm Lee is 38 g protein short with 600 kcal left, and
Today lists up to three of Lee's saved meals that fit.
- **Already exists:** saved meals with servings and optional measured yield,
  recents/frequency, day totals, targets.
- **Source constraint:** `SavedMeal` stores name, servings and optional yield
  only. It has no created/last-used stamp and no stored macro totals, so macros
  must be derived from `SavedMealItem` foods, and recency ranking needs new
  data. Restaurant items are out: FUEL-13 stays off pending permission, and
  nothing may be estimated.
- **Smallest first slice:** a Today row showing at most three saved meals within
  the remaining protein and calories. Validate tap-through and log rate versus
  normal search.
- **Weak-differentiator risk:** macro-gap suggestions need no training link, so
  this is the least Train-connected and the most likely to look generic.

## Recommendation
Lead with #1: it is the clearest Fuel × Train × Progress combination and does
not depend on a data gap. #2 needs a time-of-day check first. #3 is cheap and
could follow. Codex owns market research; none of this claims exclusivity or
demand.

## Changed
- docs/parallel/feature-discovery/CLAUDE_HANDOFF.md: this file only.

## Checks
- `git diff --check` and `python3 scripts/lint_foundation.py`: results recorded
  in the final structured result.
- UNTESTED: xcodebuild, simulator, scripts/test_ios.py (not permitted).

## Decisions and open questions
- Does `DiaryEntry.date` hold a real eaten time anywhere in the add flow? Not
  verified; Fuel owner should confirm before #2.

## Findings outside my paths
- None needing action.
