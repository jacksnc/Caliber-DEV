# Caliber next-wave implementation

November 28, 2026 · `codex/lookbook-reference-match`

## Work delivered

| Workflow | Where to try it | What it does |
| --- | --- | --- |
| Dinner Swap | Today → Meals → Dinner Swap | Pin a saved recipe or restaurant order and compare one alternative against the same diary totals. Log the chosen dinner explicitly. |
| Reuse an earlier meal | Train → History → finished lift → compare → Earlier Session → Food logged this date → Review for Today | Pick which foods and meal slot to copy in the existing diary review. |
| Cooked Batches | Fuel → Food Library → My Meals → a saved recipe → Start Cooked Batch | Record measured cooked grams or counted portions. Open Cooked Batches in My Meals to log a serving, track shared or discarded amounts, and finish the batch. |
| Remember This Barcode | Food Library → Barcode → look up a code → Remember This Barcode | Read or type the package label and confirm it. Subsequent lookups find the locally saved serving first. The same screen can edit or remove the label. |

## Files and migration

- `Models/DinnerSwapPlan.swift` and `Views/Foundation/DinnerSwapView.swift` own the dated plan and comparison. `Views/Train/WorkoutComparisonView.swift` opens the existing diary copy review.
- `Models/CookedRecipeBatch.swift`, `Services/CookedRecipeBatchEditor.swift`, and `Views/MyMeals/CookedRecipeBatchesView.swift` own the batch snapshot, tally and logging. `Models/DiaryEntry.swift` adds an optional batch ID.
- `Models/PersonalBarcodeFood.swift`, `Views/Diary/PersonalBarcodeFoodView.swift`, and `App/BarcodeLookupCoordinator.swift` store, edit and resolve the local label. `App/FoundationRuntime.swift` registers the three additive models. See [Migrating existing data](../../MIGRATIONS.md#next-wave-workflows).

## Claude Code

Both assignments ran Claude Opus 5.5 (`claude-opus-5-5`) in separate
worktrees. Personal barcode `e3bce55` landed as `a8d4ab3`. Cooked batches
`57eed23` landed as `56a75f6`. The lead reviewed the diffs, integrated them,
and made the final app and test adjustments. See the [barcode handoff](CLAUDE_BARCODE_HANDOFF.md)
and [batch handoff](CLAUDE_HANDOFF.md).

## Run and verify

Use the `Caliber (DEV)` scheme in Xcode and select a QA iPhone simulator.
Press Command-U to run the tests, or use the same destination with `xcodebuild`:

```sh
xcodebuild -project 'Caliber (DEV).xcodeproj' -scheme 'Caliber (DEV)' \
  -destination 'platform=iOS Simulator,name=iPhone 17e' \
  -parallel-testing-enabled NO \
  -only-testing:'Caliber (DEV)Tests' \
  -only-testing:'Caliber (DEV)UITests/NextWaveUITests' \
  -only-testing:'Caliber (DEV)UITests/TrainProfileUITests/testFinishedLiftComparisonOpensTheDatedFoodLog' \
  -only-testing:'Caliber (DEV)UITests/FoundationUITests/testNumberHidingRemovesNumericRoutesAndAllowsNotes' \
  -only-testing:'Caliber (DEV)UITests/RestaurantCustomizationUITests/testCustomMenuItemCanBeAddedEditedAndDeleted' \
  test CODE_SIGNING_ALLOWED=NO
python3 scripts/lint_foundation.py
```

Verification used Xcode 27.2 and a dedicated iPhone 17e simulator running iOS
27.2. Testing ran from a temporary checkout mirror to work around a macOS file
coordination stall in Documents.

- PASS · Dinner comparison showed 488 kcal and 408 kcal left based on the same diary. Pinning left the diary at 1,462 kcal. Confirming the alternative brought it to 1,942 kcal.
- PASS · The earlier workout opened the selected date and required explicit confirmation to copy a meal.
- PASS · Logging 220 g from a measured 880 g batch left 660 g. Unit tests exercised sharing, discarding, diary serving changes and deletions.
- PASS · Saving a fictional label for the Fairlife lookup gave the same reviewed values from both EAN-13 and UPC-A. Unit tests covered local persistence, replacement, removal and no provider call when a personal label exists.
- PASS · The populated SwiftData migration preserved the old diary row and nutrition, with new records initially empty.
- PASS · Number-free mode suppressed the Dinner Swap route and kept the note editor available.
- PASS · Foundation lint, scoped Swift formatting and Git whitespace checks.
- PASS · FoodCore, NutritionCore, TrainingCore and RestaurantCore ran 324 tests with zero failures.
- OPEN · Signed iPhone and camera validation. Try the four entry points on a beta device, then observe whether real users can complete a dinner change and log a second serving without help.

The combined run passed all five workflow and number-free UI checks. It exposed
an intermittent custom-menu deletion failure after a simulated save error.
The delete now detaches modifiers before explicitly removing the affected
records. This lets the same recovery path restore a failed operation without
leaving a pending SwiftData cascade. The strengthened test verifies the saved
modifier before injecting the error, then checks the restored relationship
from a fresh context. The corrected build passed all 327 app unit tests twice.

Evidence includes `final-wave.xcresult` for the five workflow and privacy UI
checks, `custom-menu-detach-probe.xcresult` for the repeated unit suite, and
`custom-menu-final-ui.xcresult` for the restaurant flow on the corrected build.

Simulator result bundles, build logs and package logs are in
`/private/tmp/caliber-next-wave-qa/` on the development Mac.
