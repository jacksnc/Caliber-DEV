# Apple HIG check for repeat logging

November 29, 2026 · iPhone SE (3rd generation) QA simulator · iOS 27.0

## Findings and changes

- The default-size barcode serving chip measured 152.2 × 42.1 pt in the compact simulator. Its button now uses a 48 × 48 pt minimum hit area and explicitly exposes the selected serving basis. Apple's general recommendation is 44 × 44 pt. [Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons)
- Scanner quantity now exposes the actual amount, including its unit, and offers a VoiceOver adjustment action. The increase and decrease buttons have explicit accessibility labels. At accessibility text sizes the result starts at the large sheet detent. The normal result still uses the compact and large detents. [Accessible controls](https://developer.apple.com/documentation/swiftui/accessible-controls), [Larger Text](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/larger-text-evaluation-criteria)
- The Frost simulator returned to barcode lookup after tapping Review and Add. The camera now waits for the product sheet to finish dismissing before it closes. This gives the lookup screen one transition at a time to open the review or correction.
- The compact simulator exposed a 22 pt native text region in the batch amount field. The shared recipe field uses the full 48 pt row as a focus target and keeps native text editing. The regression test taps 22 pt below the center and then types the amount.
- A successful batch save now shows a confirmation in Today or Fuel after the sheet closes. The shared confirmation component provides an announcement and a success haptic. Cancel and failed saves give no success confirmation. [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)

Claude Opus 5.5 reviewed the scanner and batch sources independently in `0b83aee`. The source review informed the quantity semantics, large detent and post-save confirmation. Codex implemented the changes and ran the simulator and color checks.

## Color checks

Apple HIG Expert's checker verified the text colors on the opaque Graphite and Frost fallback surfaces. All six exceeded 4.5:1. The app's separate HeliosDesign suite covers its palette and modeled glass layers.

| Element | Graphite | Frost |
| --- | --- | --- |
| Correct barcode action | 7.79:1 | 5.56:1 |
| Correct barcode supporting text | 7.91:1 | 7.65:1 |
| Batch balance caption | 9.55:1 | 7.36:1 |

## Compact iPhone verification

Apple HIG Expert returned 100/100 for the 16 measured checks in this pass. The
check covers the six opaque text/background pairs above and these ten control
frames from the compact simulator.

| Control | Standard text | Largest accessibility text |
| --- | --- | --- |
| Selected serving | 152.2 × 46.0 pt | 287.5 × 137.0 pt |
| Increase quantity | 46.0 × 46.0 pt | 48.0 × 48.0 pt |
| Correct barcode result | 343.0 × 48.0 pt | 343.0 × 187.5 pt |
| Batch quick-log shortcut | 343.0 × 48.0 pt | 343.0 × 401.0 pt |
| Batch save | 343.0 × 74.5 pt | 343.0 × 179.5 pt |

Simulator tests opened the correction editor with the scanned code, canceled
back to the product, and verified the selected serving and quantity with units
in the accessibility tree. Batch tests opened the same batch from Today
and Fuel, focused the amount from outside the text bounds, saved a portion,
verified the new balance and confirmation, and canceled a second log.

- Six scanner UI tests passed on the final build. The review carried the
  selected 200 g into an editable form in Graphite and Frost at both text
  sizes. Both correction tests passed after the dismissal change.
- Both Frost Batch Quick Log UI tests passed at standard and largest
  accessibility text.
- Scanner screenshots from both themes show wrapped text and the large
  detent at the largest size. On the compact detent, the review button sits
  at the bottom edge. The test reaches it by scrolling the sheet.

## App regression checks

- The iOS 27.2 iPhone 17e simulator passed all 327 app unit tests. The iOS 27.0
  run passed 326 app unit tests and reported a SwiftData model cast crash in
  `nextWaveMigratesExistingDiaryWithoutChangingNutrition()`. The same test
  passed on iOS 27.2. This pass includes no schema changes.
- The HeliosDesign suite passed all 48 tests. Foundation lint and strict
  Swift formatting checks passed for the changed Swift files.
- Physical iPhone checks remain for VoiceOver swipe order, spoken quantity
  adjustment and the post-save haptic.
