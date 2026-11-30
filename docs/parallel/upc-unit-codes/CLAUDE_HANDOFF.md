# Claude handoff — upc-unit-codes/upc-unit-code-review — 2026-11-19

- Seed: a4f1ea17672b05772b971fdd5739634e7ac4f7f3   Branch: claude/upc-unit-code-review   Head: see commit adding this file
- Status: done (read-only source review; no code or test edits)

Scope I reviewed: the `git diff 1c5ccc3 a4f1ea1` changes to
`scripts/build_packaged_database.py`, `scripts/test_build_packaged_database.py`,
`PackagedFoodCatalog.swift` and its tests, `BundledBarcodeService.swift`,
`PackagedBarcodeTests.swift`, `PackagedFoodDatabaseManifest.json`,
`docs/evidence/packaged-import/barcode-coverage.json`, plus a repo-wide grep for
leftover April-2026 Branded pins.

## Changed
- docs/parallel/upc-unit-codes/CLAUDE_HANDOFF.md: this review.

## Checks
- Source reading of the diff and the surrounding importer, reader and service code: done.
- UNTESTED: Python unit tests, `swift test`, `scripts/lint_foundation.py`, the
  importer `--check` rebuild (needs the archive, and downloads are out of scope),
  `xcodebuild`, simulator, `scripts/test_ios.py`. None of these were run. Every
  runtime statement below comes from reading the source only.

## Verdict on the focus areas (no defects found)
- **Unit aliases** (`build_packaged_database.py:287`): `{"g","grm"}→"g"` and
  `{"ml","mlt"}→"mL"` after `strip().casefold()`. This is an exact lookup, not a
  prefix match, so `GM`, `MG`, `IU`, `MC` and `oz` still return `None` and are
  rejected as `unsupported_or_invalid_serving_basis`. `basis_unit` and
  `serving_unit` both take the normalized unit. The per-basis nutrient maxima in
  `gather_nutrition` (`:333`) and the Swift `servingUnit == basisUnit` guard
  (`BundledBarcodeService.swift:87`) therefore treat GRM/MLT rows the same as
  g/ml rows. Serving math is still `per100 × quantity/100`. `basisGrams` is set
  only for `g`. There is no mL↔g conversion.
- **Latest-record selection** (`latest_candidates`, `:227-267`): unchanged.
  Ranking happens on all branded rows before `product_metadata`, so the alias
  change only affects eligibility of the newest row. An older complete row still
  cannot replace a newer incomplete one. The 98 GTINs absent from the new
  release fit this no-fallback rule.
- **Release/hash pins**: the archive name, URL, SHA-256, `SOURCE_ID`, `RELEASE`
  and `RELEASE_DAY` in the importer match the manifest `source` block and the
  `PackagedFoodCatalog.swift:70,181-184` guards. The test fixtures match too.
  The manifest `productCount` (402,991) matches the README and handoff.
- **Resource bounds**: the 500,000 ceiling is the same in the importer
  (`MAX_PRODUCT_COUNT`), the reader (`PackagedFoodCatalog.swift:169`), the
  manifest gate (`BundledBarcodeService.swift:26`) and the 500,001 rejection
  test. The 81,235,968-byte database fits under both the importer's
  96,000,000-byte limit and the reader's 96 MiB limit (that mismatch was already
  there and is harmless).
- **Manufacturer overrides**: the label catalog is unchanged. `lookupFood`
  checks `labels` first (`:54`) and `searchFoods` drops overridden GTINs
  (`:69-75`), so Core Power 811620021951 keeps the reviewed per-bottle label
  even though it is now in USDA (`bundledHit: true`). The count arithmetic
  402,991 + 1 = 402,992 is consistent with the additions filter (`:42-46`).

## Findings (actionable, outside my write ownership)
1. **User-facing notice still names the old Branded release.**
   `Caliber (DEV)/Resources/ThirdPartyNotices.txt:37` says "Branded Foods
   April2026". `FoundationSettingsView.swift:11` shows this file in Settings,
   while each product's attribution now says "Release 2026-10". Suggested fix:
   change it to October 2026 (2026-10-29). Owner: Codex.
2. **License record still pins the April archive and hash.** `docs/LICENSES.md:66-68`
   gives the 2026-04-30 URL, 448,767,220 bytes and SHA-256 `26050a5d…`. The
   shipped resource uses the 2026-10-29 archive (451,954,262 bytes,
   `17f1e52e…`). Add an October entry or supersede the old one. Owner: Codex.
3. **Rebuild instructions point at the old archive.**
   `docs/PACKAGED_FOOD_VERIFICATION.md:59` runs `--check` against
   `…_2026-04-30.zip`. `verify_archive` would now reject that file because of
   the pinned hash, so the documented reproduction command fails. Owner: Codex.
4. **Coverage docs and ADR are stale.** `docs/PACKAGED_FOOD_IMPORT.md:5-10`
   (289,015 / April 2026 / 350,000 ceiling / 3/6 hits) and
   `docs/adr/014-offline-packaged-foods.md:19-25` (289,015, 350,000, "source
   hash unchanged") now contradict the October release, the 500k ceiling and
   the 5/6 sample hits. Add a superseding section. Owner: Codex.
5. **Weak attribution assertion (test nit).** `Caliber (DEV)Tests/PackagedBarcodeTests.swift:26`
   expects `attribution.contains("2026-04")`, but the fixture's
   `publicationDate` is `"2026-04-30"` (`:11`). The "Published …" text alone
   makes the test pass, so it does not show that `source.release` is
   interpolated. Suggested fix: use a distinct release in the fixture (e.g.
   `"2026-10"` with publication `"2026-04-30"`) and assert
   `contains("Release 2026-10")`. Owner: Codex.

## Decisions and open questions
- Recommendation, not a defect: no test checks a real record whose source unit
  was GRM or MLT. About 114k records depend on USDA normalizing nutrients for
  GRM/MLT-coded rows to 100 g / 100 mL, the same as for g/ml. That is the
  premise of the alias, and GS1 T0055 backs only the unit meaning. A cheap
  safeguard would be to add one known GRM-coded and one MLT-coded GTIN to
  `bundledPackagedCollectionResolvesRealMassAndVolumeRecordsOffline`, with
  values checked against the FDC record page.

## Findings outside my paths
- Findings 1–5 above (do not fix on this branch; lead owns those paths).
