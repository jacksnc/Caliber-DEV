# Claude handoff — next-wave-build/wave-personal-barcode — 2026-11-28

- Seed: 0853c86   Branch: claude/wave-personal-barcode   Head: see `git log -1` (code commit e3bce55)
- Status: done (needs lead schema registration and Xcode/simulator verification)

## Changed
- `Caliber (DEV)/Models/PersonalBarcodeFood.swift`: new `@Model PersonalBarcodeFood` (gtin14 key,
  normalized barcode, name, serving text, optional label grams, 4 values, dates), its `.product`
  (`sourceName "Your saved label"`, `isPersonal`, a no-route `caliber://personal-barcode/<gtin14>`
  URL), `PersonalBarcodeFoodDraft` (validate; `apply(FoodEntryPrefill)`), `PersonalBarcodeFoodError`,
  and `@MainActor PersonalBarcodeFoodStore` `find`/`save` (upsert; one record per GTIN)/`remove`.
- `Caliber (DEV)/Services/BarcodeNutritionProduct.swift`: `var isPersonal = false`.
- `Caliber (DEV)/App/BarcodeLookupCoordinator.swift`: `personalLookup` closure checked first in
  `findProduct` (before offline and online, so no network or permission is needed);
  `@Published completedCode` = normalized code of any finished lookup (found, wrong match, not found,
  offline, failed, permission pending); nil for invalid codes, while busy and after `cancel()`.
- `Caliber (DEV)/Views/Diary/BarcodeFoodLookupView.swift`: wires `personalLookup` to the
  environment `modelContext` (also used by the camera, which shares the coordinator). Result section
  is titled "Your saved label" for a personal hit. A "Remember This Barcode" (or "Edit or Remove Saved
  Label") row appears only when `completedCode` equals the normalized field code. The sheet is keyed
  by that code; after save it re-looks-up only if the field still holds the same code (local hit, no
  network); after removal it does not re-query, it shows a status line. A code handed back from the
  camera that the camera already looked up keeps that finished lookup so it can be remembered.
- `Caliber (DEV)/Views/Diary/LabelScannerView.swift`: optional `onUseValues` callback; when set,
  "Use These Values" returns the prefill instead of opening `AddFoodView`. Default behaviour unchanged.
- `Caliber (DEV)/Views/Diary/PersonalBarcodeFoodView.swift`: new form for one fixed code: read label
  (pushes `LabelScannerView` with callback), manual name/serving/optional grams/4 values, Save or
  Replace, Remove with confirmation. Nothing is logged here.
- `Caliber (DEV)Tests/PersonalBarcodeFoodTests.swift`: 8 Swift Testing cases: UPC-A/EAN-13/GTIN-14
  identity and bad check digits; exact values with no ml→g; validation errors store nothing;
  replace-in-place and code-scoped removal; on-disk relaunch; personal found before offline and
  online (neither called) and catalogs answer again after removal; `completedCode` semantics; prefill.

## Checks
- UNTESTED: `xcodebuild`, simulator, `scripts/test_ios.py` (not allowed in this run).
- UNTESTED: `python3 scripts/lint_foundation.py` — not present in this sparse checkout.
- UNTESTED: `swiftc -parse` / any compile — the sandbox refused the command. Code is unbuilt;
  please build and run `PersonalBarcodeFoodTests` and `BarcodeCoordinatorTests`.

## Decisions and open questions
- Lead must add `PersonalBarcodeFood.self` to the shared `Schema([...])` in `FoundationRuntime`;
  the lookup fetches it, so an unregistered model will fail at runtime.
- The new test file and view/model files need target membership if the project is not using
  synchronized folders (`project.pbxproj` is lead-owned).
- Grams are stored only when the person types the label's printed gram weight; otherwise the
  review opens on portions of the stated serving (no ml→g, no estimated mass).
- Removal intentionally does not re-run the lookup, so it never sends the code online on its own.
- From inside the camera, a wrong catalog match shows the normal product sheet; remembering happens
  from the lookup form after the camera closes (the camera view is outside my paths).

## Findings outside my paths
- `FoodNutritionReviewView` always shows "View Source" with `reference.sourceURL`. For a saved label
  the URL is an unrouted `caliber://` link (no-op). Suggest hiding the link when the reference id/source
  is personal (e.g. pass `product.isPersonal` through `FoodNutritionReference`). Owner: Codex.
- UI test fixture (`--barcode-fixture`) would need an in-memory store with the model registered to
  exercise Remember → relaunch → scan; not added here.
