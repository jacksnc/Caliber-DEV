# Reference refresh — 2026-11-18

## Delegation

Claude review `cb07f54` checked with `delegate.py check` (no ownership
violations), read in full, and integrated as `178d71c`. Source review only;
Claude did not run a simulator. Estimated run cost reported by the delegation
runner: $1.47. Session: `0423af0b-2ffe-4851-ac16-832879108619`.

## Codex corrections

- Restore the destination summary and past/future badge below the meal menu.
- Give the meal menu a full 48-point label and stable accessibility identifier.
- Stack capture icons above titles; use adaptive widths at normal text sizes.
- Apply Left/Eaten to the visible balances through the existing Figure formatter.
- Keep captions as localized Text rather than interpolating LocalizedStringKey.
- Restore spoken macro units and detail hints.
- Freeze each Today meal request's date and defer external widget navigation.
- Underline today's weekday in addition to color; mark Meals as a header.
- Update meal-menu and Train-deck test navigation to the actual controls.

## Verification

- Initial direct Lunch entry in Graphite/Frost and Today Deck button/swipe tests:
  2 passed in `reference-refresh-check.xcresult`.
- Exported screenshots inspected. Capture titles broke into fragments; corrected.
- First regression rerun exposed a 34-point menu target and accessibility wrappers;
  corrected without reducing the test assertions. The rerun also identified a
  LocalizedStringKey interpolated as debug text; corrected to localized Text.
- Final focused rerun: 3 passed, 0 failures; menu/portion review, direct Lunch
  entry in both themes, and nutrition detail pages/swiping. Final Graphite food
  search and Frost Today screenshots exported and visually inspected. Result bundle under
  `/tmp/caliber-iphone-signing.zz2jKs/reference-refresh-reviewed.xcresult`.
- Strict foundation lint and `git diff --check`: passed after formatting.
- Full compact/AX5 suite, physical VoiceOver, midnight editor and widget-link
  interaction remain unverified on this revision. No personal device data changed.
