# Offline UPC expansion — November 19, 2026

## Delivery

- 289,015 eligible USDA Branded products, up from 50,000; no eligible product
  omitted by the new ceiling. April 2026 archive/source hash unchanged.
- Three reviewed label records (existing Oikos plus two new single-bottle
  Fairlife labels). Oikos overrides an existing GTIN; Fairlife adds two missing
  identities, giving 289,017 unique local barcode matches.
- Database 57,421,824 bytes; SHA-256
  `44e270edf5af08628267514b14478f51bf420538afad20a0ab0bf800eb5884b9`.
- Explicit ceilings remain: 350,000 products; importer 96,000,000 bytes,
  reader 96 MiB. Schema, provenance and integrity checks unchanged.

## Fairlife factual review

Reviewed November 19 against manufacturer nutritional information and matching
single-bottle retailer UPC specifications. These UPCs are not guessed or
assigned to other flavors, sizes or multipacks. Gram mass is unknown.

| Product | UPC | Per bottle | kcal | Protein | Carbs | Fat |
|---|---|---|---|---|---|---|
| Chocolate Core Power 26 g | 811620021951 | 414 mL | 170 | 26 g | 8 g | 4.5 g |
| Chocolate Core Power Elite 42 g | 811620020633 | 414 mL | 230 | 42 g | 9 g | 3.5 g |

Sources:
- https://fairlife.com/core-power/chocolate-protein-shake/
- https://www.target.com/p/-/A-78824043
- https://fairlife.com/core-power/chocolate-protein-shake-42g/
- https://www.target.com/p/-/A-78824046
- Pinned USDA dataset provenance/license: existing manifest and ADR-014.

## Verification

- PASS: pinned-archive import verified hash before streaming. All 289,015
  canonical codes and 863,127 equivalent padded forms pass the SQLite audit.
- PASS: 29 Python builder/label-import tests.
- PASS: FoodCore BarcodeTests, 28 cases.
- PASS: 12 packaged-reader Swift tests (including 42 malformed-row parameter
  cases), oversized resource/350,001-row bounds, and canonical identity checks.
- PASS: complete app unit target, 16 XCTest cases plus 249 Swift Testing tests.
  Includes both Fairlife UPCs in 12-, 13- and 14-digit forms, exact per-bottle
  nutrition, retained Oikos correction, mass/mL separation and legacy records.
- PASS: Fairlife native offline review UI on isolated iPhone 17 QA simulator:
  EAN-13 `0811620021951`, one bottle 170 kcal, two portions 340 kcal; no gram
  field or fabricated density. Exported screenshot inspected.
- PASS: foundation lint, scoped swift-format lint, git diff checks.

Commands: `PYTHONPATH=scripts python3 -m unittest
scripts/test_build_packaged_database.py scripts/test_import_label_foods.py`;
`swift test --filter packaged` in CaliberFoundation; `swift test --filter
BarcodeTests` in FoodCore; `python3 scripts/audit_barcode_coverage.py`;
Xcode test scheme `Caliber (DEV)` with isolated build copy and QA simulator.

Native evidence under `/tmp/caliber-iphone-signing.zz2jKs`:
`upc-expansion-reviewed.xcresult` (UI pass plus initial fixture issue) and
`upc-expansion-unit-final.xcresult` (all app units pass). Initial test selectors
omitted global tests; the complete target was then run. One malformed-label
fixture assumed the first row always used grams: fixed it to set both mass and
volume explicitly, preserving the contradictory-basis rejection assertion.

## Limits

No optical-camera test or claim of broad market hit rate. Historical convenience
basket is 3/6, not statistically representative. The owner's exact missed
Fairlife bottle remains unidentified pending its UPC/flavor/size. Public source
records can lag packages; source/serving review and editable personal values
remain. Online providers, personal data and the installed iPhone app unchanged.
