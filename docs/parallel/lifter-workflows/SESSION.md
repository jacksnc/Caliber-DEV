# Lifter workflows verification

November 28, 2026 · `codex/lookbook-reference-match`

| Feature | Entry point and first version |
| --- | --- |
| Portion preview | Barcode and search review, saved recipe review and restaurant item review. The draft shows balances before and after for the selected diary date. |
| Lift comparison | Train → History → completed workout → Compare with an earlier session. Compare working sets for the same lift and gym, with a dated diary view. |
| Saved orders | Save as Order in a restaurant builder. Open from Food Library → My Meals. Menu changes require review and personal portions can be edited before logging. |
| Day plan | Today → Plan Your Day. Save a lifting or rest preset to the date. Open its plan comparison in Today or that day's Fuel diary. The plan is a separate reference alongside Profile goals. |

## Claude Code

Both workstreams ran Claude Opus 5.5 (`claude-opus-5-5`) in dedicated sparse
worktrees. The lead checked ownership and reviewed the actual diffs.

- Workout comparison `ece38bd` integrated as `009400a`. The first Claude run
  reached its turn cap and the resumed run committed the reviewed changes.
- Saved restaurant builds `1b4ad16` integrated as `f8a8c13`. The handoff from
  `817a54a` is included as CLAUDE_RESTAURANT_HANDOFF.md.
- Estimated total CLI usage was $4.62. Xcode validation ran on the lead side.

## Verification

QA used the iPhone 17e simulator on iOS 27.2 and Xcode 27.2. The original
workspace hit a macOS file coordination stall. A temporary build copy with the
tracked inputs and current edits resolved it.

- PASS · 305 app unit tests (16 XCTest and 289 Swift Testing), including a
  populated SwiftData migration, plan retries and dated snapshots, order restore and
  removal, and the exercise and local-date matching rules.
- PASS · Fairlife barcode portion preview changed a saved balance from 38 g
  left to 12 g left for one bottle and to 14 g above goal for two. The diary
  stayed at the prior 1,462 kcal when the review was closed.
- PASS · Oikos Pro name search continued to show the reviewed labeled serving.
- PASS · A completed exercise opened an earlier matching session and its dated
  food records.
- PASS · Chipotle double eligibility, order save/reopen, and order removal
  through the My Meals swipe action.
- PASS · A custom day plan appeared in Today and Fuel while the Today calorie
  balance continued to follow the Profile goal.
- PASS · Foundation and scoped Swift formatting lint and Git whitespace checks.
- OPEN · Physical iPhone and TestFlight validation.

The final Xcode result contains 307 passing checks, including the complete app
unit suite and the two UI reruns after the last source refinements. The
restaurant rerun covers the remaining save, reopen, and remove flow. The
simulator emitted an invalid-frame warning during barcode navigation before
the review screen opened.

A failed-order-removal test exposed SwiftData re-insertion behavior. The
delete now uses its own context. The regression suite also caught a duplicate
modifier when restoring a failed custom-menu delete. Restoring the inverse
once resolved it.

Local evidence bundles are in `/private/tmp/caliber-lifter-qa/`
(`final.xcresult`, `workflows.xcresult`, `restaurant-rerun.xcresult`).
