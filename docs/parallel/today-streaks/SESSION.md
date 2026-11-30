# Today streaks checkpoint

Claude’s source review `76b3df8` passed the ownership check and was integrated
as `f7d62ca`. The review ran in its own checkout. Claude’s shell checks were
unavailable. Codex ran the tests and simulator verification.

The implementation normalizes midnight transitions, excludes incomplete dates
from macro eligibility, suppresses both counts during a pause and uses the saved
equation form’s floor when available. Goal checks use the same 90% and 110%
bounds as Macro Mix with one floating-point step of tolerance. Tests cover
same-day sums, both bounds, stale streaks after gaps, DST, goal edits, invalid
logs and the pause. The app explains the use of current goals for earlier dates.

- PASS · 12 focused core tests across NutritionStreaks and MacroMix.
- PASS · iPhone 17 Graphite with opt-in, distinct counts and opt-out.
- PASS · Today Deck named pages and swipe regression.
- PASS · Foundation and scoped Swift formatting checks.
- PASS · Frost at maximum Dynamic Type and number-free regression on compact iPhone SE QA.

The first Graphite audit caught wrapping in Today’s existing Fuel balances.
Allowing the balance labels to expand vertically cleared the repeat audit.
Graphite and compact Frost screenshots were inspected. Physical-device installation is pending.
Native test results are in today-streaks-final.xcresult and today-streaks-compact.xcresult.
