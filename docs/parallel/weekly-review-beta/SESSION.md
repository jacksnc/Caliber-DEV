# Weekly review beta handoff

November 29, 2026 · `codex/lookbook-reference-match`

## Try the build

| Workflow | Where to open it | What to verify |
| --- | --- | --- |
| Diary coverage | Fuel → Day review, then Progress → Nutrition | Mark a logged date finished, switch it to partial, and clear it. The coverage strip distinguishes all three from an empty date. The average includes all days with diary entries. |
| Training block | Train → finished workout → lift → Review Training Block | Switch between four and eight weeks. Open a session for its original sets and the food rows saved on the date the workout started. |
| Diary CSV | Fuel → Food Library → Import Diary CSV | Preview the [fictional sample](diary-sample.csv). In a test diary, confirm the import and preview the file again to see the existing IDs flagged. |

The CSV uses UTF-8 and the exact header in the sample. Supply a unique UUID
for each entry, a local date in YYYY-MM-DD, and one of breakfast, lunch,
dinner, or snack. Food and serving description can be quoted. Supply a
positive quantity and explicit nonnegative kcal, protein, carbohydrate and
fat per serving. Use a period for decimals. The parser accepts up to 500 rows
and 512 KB. Preview reports malformed values and existing IDs. Import saves
the ready rows together after confirmation. Rows under review are skipped.
Keep the source IDs if you make a corrected copy of an import file.

The pilot uses the Caliber layout while we collect sample exports from
testers. Day review marks are device-local preferences. The app stores CSV
entries in the same diary model it uses for manual food logging.

## Verify locally

```sh
xcodebuild -project 'Caliber (DEV).xcodeproj' -scheme 'Caliber (DEV)' \
  -destination 'platform=iOS Simulator,name=Caliber HIG QA Compact' \
  -parallel-testing-enabled NO \
  -only-testing:'Caliber (DEV)Tests' \
  -only-testing:'Caliber (DEV)UITests/WeeklyReviewUITests' \
  test CODE_SIGNING_ALLOWED=NO
python3 scripts/lint_foundation.py
```

The pre-batch diary fixture contains one fictional meal. It was generated in a
separate iOS 27.2 test-host run using the legacy `PreviousDiaryStore` schema
from `38b02e8` and copied with SQLite's backup API. The migration test opens a
private copy with the current schema and verifies the original ID, date, meal,
note, serving nutrition, and absent cooked-batch link.

## Verification

| Check | Result |
| --- | --- |
| SwiftData migration | The pre-link diary opened on iOS 27.0 and 27.2 and preserved the meal, note and all four nutrition values. The original test host crashed while using the old model type on iOS 27.0. The migration test now opens a store made in a separate run. |
| Populated Progress | The compact iPhone test reproduced an iOS 27.0 Charts crash. All marks now share the weight axis label. The populated view passed at standard and largest accessibility text, and Fuel's changes updated the coverage summary. |
| Training block | Verified date and gym filtering, working sets, shared diary dates and drilldown to the dated food on the iPhone SE and iPhone 17e simulators. |
| CSV pilot | Unit checks cover quoted fields, exact quantity scaling, invalid rows, duplicates, stale preview and rollback. The Food Library link opened the import screen on both simulators. |
| Tool checks | Foundation and scoped Swift formatting lint passed. Strict Dynamic Type lint passed on three views. FoodCore passed 142 tests and HeliosDesign passed 48. |
| Signed iPhone | The development app and widget were signed for the paired iPhone 16 Pro. The app installed and launched, and both processes were visible on the phone. |

All 345 app unit tests passed on both runtimes. Four targeted compact
iPhone UI tests passed on iOS 27.0. Three targeted iPhone 17e UI tests
passed on iOS 27.2.

Claude Opus 5.5 supplied the training service, view and tests in
`6a8f098` with handoff `8bdca51`. The integrated code uses the shared diary
coverage and workout session selection and observes review marks from the
runtime. Codex verified the integrated build.

## Physical beta tasks

- Scan the Fairlife bottle and compare the exact package, serving and label.
  Correct a mismatch, relaunch in airplane mode and rescan.
- Record a second serving from a measured batch on a separate date. Compare
  the time with the tester's usual workflow and confirm the remaining grams.
- Save one set and one food entry after a cold offline launch. Reconnect and
  check that each is present once. Check VoiceOver reading order and save
  feedback in Graphite and Frost.
