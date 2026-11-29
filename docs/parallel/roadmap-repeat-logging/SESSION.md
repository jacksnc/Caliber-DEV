# Repeat logging build

November 29, 2026 · `codex/lookbook-reference-match`

## What to try

| Workflow | Where it opens | Behavior |
| --- | --- | --- |
| Batch Quick Log | Today → Meals or Fuel → daily summary → Log a Batch Serving | Opens the newest active batch with food left. Review the amount and meal, then save to the date shown on that screen. The meal starts from this batch's last serving, or Lunch for its first serving. |
| Batch management | Food Library → My Meals → Cooked Batches | Open prior batches, adjust shared or discarded quantities, or finish a batch. |
| Inline barcode correction | Food Library → Barcode → typed or camera result → Wrong product or serving? | Review the physical label for the exact code. The same card offers Edit or Remove Saved Label when a personal label is displayed. A lookup with no result still offers Remember This Barcode. |

The batch shortcut uses the existing serving editor and arithmetic. The date is captured when the editor opens. The displayed stock follows recorded servings, sharing and discard amounts. Both barcode entry points use the existing local saved-label editor. A saved label becomes visible in the result. The serving review is still a separate action before any diary write.

## Files and migration

- Batch routing is in `Views/Foundation/TodayFoundationView.swift` and `Views/Diary/DiaryView.swift`. The shared view and form are in `Views/MyMeals/CookedRecipeBatchesView.swift`.
- The barcode result and handoff are in `Views/Diary/ScannedProductSheet.swift`, `Views/Diary/BarcodeScannerView.swift` and `Views/Diary/BarcodeFoodLookupView.swift`. `PersonalBarcodeFoodView.swift` exposes the exact code as the barcode row's accessibility value.
- `Services/NextWaveUITestFixture.swift` and `NextWaveUITests.swift` cover the repeat serving and camera correction with fictional inputs. No data migration is required.

## Claude Code

Claude Opus 5.5 submitted `18e86aa` from its isolated worktree. The three owned source files and [handoff](CLAUDE_HANDOFF.md) were checked before integration. The lead also matched the scanned code when following the normal review action and ran tests against the complete app.

## Physical beta task

Use the signed development build and a package in hand.

1. Start a measured 880 g batch. Log 220 g and record 100 g shared. On the next diary date, find the batch from Today or Fuel and log 200 g. Check for 360 g left. Also observe a new tester starting from an empty saved recipe list.
2. Where a scan returns the wrong size, choose Wrong product or serving? and enter or read the label. Compare the serving and all four values with the package. Confirm that the diary stays the same until a portion is logged. Rescan after a cold launch in airplane mode, then explicitly review the saved label.
3. On the same phone, test an active workout and a saved-food log after a cold start without signal. Restore connectivity and confirm the set and meal stay saved once each. Record a camera decode separately from the correctness of the matched product and serving.

Compare time for the second batch serving with the tester's usual workflow. The roadmap calls for at least a 25% improvement and real repeat use on at least two separate days. The simulator provides functional evidence and does not measure those human outcomes. The next beta also needs an explicit partial-day marker and a limited portability test.

## Reproduce the app checks

```sh
xcodebuild -project 'Caliber (DEV).xcodeproj' -scheme 'Caliber (DEV)' \
  -destination 'platform=iOS Simulator,name=Caliber Lifter Workflows QA' \
  -parallel-testing-enabled NO \
  -only-testing:'Caliber (DEV)Tests' \
  -only-testing:'Caliber (DEV)UITests/NextWaveUITests' \
  -only-testing:'Caliber (DEV)UITests/ThemeIntegrationUITests/testGraphiteScanResult' \
  -only-testing:'Caliber (DEV)UITests/FoundationUITests/testNumberHidingRemovesNumericRoutesAndAllowsNotes' \
  test CODE_SIGNING_ALLOWED=NO
python3 scripts/lint_foundation.py
```

## Verification report

| Check | Outcome |
| --- | --- |
| Next-day repeat serving | Pass. The fixture carried 220 g eaten and 100 g shared from an 880 g cook. Today and Fuel both showed 360 g left after a 200 g serving on the next day. The shortcut skipped a newer batch with no remaining food. |
| Barcode result correction | Pass. Typed results opened label correction, saved label values returned through UPC-A and EAN-13, and a camera fixture carried its own code even after a different code was typed. Cancel returned to the original product. |
| App regression | Pass. 327 unit tests and seven simulator UI checks. Results are in `/private/tmp/caliber-repeat-logging-qa/regression.xcresult`. |
| Package and formatting checks | Pass. 142 FoodCore tests, 33 NutritionCore tests, Foundation lint, scoped Swift lint and Git whitespace checks. |
| iPhone signing | Pass. The locally signed Debug app and widget verified, and both embedded profiles cover the paired iPhone. |
| Physical use | Pending. The signed app was built locally. The real camera, cold start without signal and timed beta tasks still need to run on the device. |

The local signed development app is at `/private/tmp/caliber-repeat-logging-qa/SignedDerivedData/Build/Products/Debug-iphoneos/Caliber (DEV).app`.
