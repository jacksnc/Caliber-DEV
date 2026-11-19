# Second UPC expansion — November 19, 2026

## Outcome

402,991 bundled database products; 402,992 distinct local matches after reviewed
label overrides, up from 289,017. The new database adds 114,074 GTINs; 98 previous
GTINs do not qualify under the newer release's rules. No fallback restores older
ineligible nutrition. This is reference coverage, not a market-wide match rate.

Source: official USDA October 29, 2026 Branded CSV, 451,954,262 bytes, locally
computed SHA-256 `17f1e52ea91854d8c6c266487597bf1dd6ce63441bfe27c9e61f64e2768440c7`.
The download link was read from https://fdc.nal.usda.gov/download-datasets/.
This hash is a reproducibility pin computed from the download, not a claimed
publisher-issued checksum. Source terms remain public domain/CC0-1.0.

Output: 81,235,968 bytes, SHA-256
`60fef1396bddd64effabf50d88ea7c868df635f0d5d5618caec53d90f2d266fd`.
GRM→g and MLT→mL are exact GS1 T0055 aliases:
https://gs1.se/en/guides/documentation/code-lists/t0055-unit-of-measure/.
The old parser would import 288,534 October records; aliases recover 114,457
additional complete eligible records. GM/MG/IU/MC/oz/blank remain unsupported.
Nutrition remains per source 100 g or 100 mL, with no density inference.

## Checks

- PASS: 30 Python importer/label tests, including positive GRM/MLT cases and
  continued unknown-unit/nonfinite/missing-nutrient rejection.
- PASS: 12 packaged-reader Swift tests, including 42 malformed-data cases,
  source pins, 500,001-row rejection, file bounds and canonical GTIN identity.
- PASS: full resource audit: 402,991 codes / 1,200,796 equivalent padded forms.
  Convenience regression basket 5/6; no statistical retail coverage inference.
- PASS (checkpoint): complete app units, 16 XCTest + 249 Swift Testing tests.
  Updated exact combined count and provenance release banner verified.
- PASS: retained Fairlife per-bottle native review/quantity case on the QA
  simulator. Manufacturer labels override raw public records.
- PASS (final): complete app units, 16 XCTest + 250 Swift Testing tests, with
  real GRM and MLT records and stronger provenance attribution assertion.
- PASS: Barilla native offline review with 56 g and 199.92 displayed calories;
  exported screenshot inspected. The existing keyboard invalid-frame warning
  remains a separate beta issue; no warning-free runtime claim.
- PASS: strict foundation lint and diff checks before the review checkpoint.

Raw source-unit inspection: FDC 2775632 / GTIN 00012700000075 has 56 GRM;
FDC 2678094 / GTIN 00811620021951 has 414 MLT. These exact rows were read from the
pinned archive's branded_food.csv. The canonical database keeps 56 g / 414 mL.
Evidence details: docs/evidence/packaged-import/unit-code-refresh.json.

## Independent Claude review

Claude source review 945a288 checked ownership, read in full and integrated as
`dd3975c`. No code defects found. Codex resolved the stale Branded release notice,
license/source record and rebuild command; added superseding coverage/ADR docs;
strengthened the release assertion; and added real raw-unit record checks.
Claude did not run code or a simulator. Its reported run cost estimate: $0.83.
The owner's standing automatic-Claude preference is recorded in AGENTS.md.

## Retained failures / corrections

- First Barilla UI check exposed `199.92000000000002` in the display. The shared
  review overview now uses locale-aware maximum-two-decimal display formatting.
  Stored values and lossless numeric-editor formatting remain unchanged.
- The new direct catalog test initially omitted `try` inside Swift Testing's
  `#require` closure; corrected before the final native rerun.

## Reproduce

`python3 scripts/build_packaged_database.py --archive /path/to/FoodData_Central_branded_food_csv_2026-10-29.zip --check`
uses the pinned archive. Python: `PYTHONPATH=scripts python3 -m unittest
scripts/test_build_packaged_database.py scripts/test_import_label_foods.py`.
Reader: `swift test --package-path Packages/CaliberFoundation --filter packaged`.
Audit: `python3 scripts/audit_barcode_coverage.py`.
Native scheme `Caliber (DEV)` in isolated build copy
`/tmp/caliber-iphone-signing.zz2jKs`; QA simulator only. Bundles:
`upc-unitcodes-unit.xcresult`, `upc-unitcodes-ui.xcresult`,
`upc-unitcodes-final-reviewed.xcresult`.

No private model migration, provider activation, optical camera certification,
physical-device install or minimum-iOS runtime claim. Existing personal logs
remain independent. The owner's exact missed bottle still awaits its UPC.
