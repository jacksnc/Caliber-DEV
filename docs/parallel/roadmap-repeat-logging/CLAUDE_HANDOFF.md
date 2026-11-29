# Claude handoff — roadmap-repeat-logging/roadmap-inline-barcode — 2026-11-28

- Seed: c588757   Branch: claude/roadmap-inline-barcode   Head: see `git log -1`
- Status: done (source only; nothing compiled or run)

## Changed
- `Caliber (DEV)/Views/Diary/ScannedProductSheet.swift`
  - `ScannedProduct` gains `var completedCode: String? = nil` (the normalized code of the
    finished lookup that found the product). The memberwise `ScannedProduct(product:)` still works.
  - New `ScanCorrection { foundIdentifier, savedLabelIdentifier, action }`.
  - `ScannedProductPanel.init` gains a trailing `correction: ScanCorrection? = nil`, so existing
    trailing-closure calls still work. When it is set, the card shows a second action
    below "Review and Add to <meal>". The action is a plain button, at least 48 pt high, with
    wrapping text and a footnote:
    - catalog result: "Wrong product or serving?" plus "Check the label on your package and
      save it for this exact barcode. Nothing is logged." It uses `foundIdentifier`.
    - personal result (`product.isPersonal`): "Edit or Remove Saved Label" plus the existing
      "You saved this label for this exact barcode on this device." It uses
      `savedLabelIdentifier`.
  - `ScannedProductSheet` gains `var correction: ScanCorrection? = nil` and passes it on.
    Source/serving display, chips, tiles, badges and the review button are unchanged.
- `Caliber (DEV)/Views/Diary/BarcodeScannerView.swift`
  - New `var onCorrect: ((String) -> Void)?` (last property; nil means no correction, so
    other callers of the scanner are unchanged).
  - The sheet's product carries `coordinator.completedCode`. The correction is offered only
    when `onCorrect != nil` and that code is non-nil. It uses `scanResultCorrect` or
    `scanResultEditSaved`.
  - `openCorrection(code)` follows `openReview`: it sets `didFinish`, calls `onCorrect(code)`,
    sets `scanned = nil`, stops the capture and calls `dismiss()`. This asks both the product
    sheet and the full-screen camera to close. Because `didFinish` is set, `resumeScanning` does
    not cancel the coordinator, so the finished lookup survives.
- `Caliber (DEV)/Views/Diary/BarcodeFoodLookupView.swift`
  - Typed found card: `correction` is built from `rememberableCode`, the existing exact
    normalized `completedCode` guard. It uses `barcodeCorrect` for a found product and
    `barcodeEditSaved` for a personal one, and opens the existing `PersonalBarcodeFoodView`
    sheet for that exact code.
  - The separate section now appears only for a finished lookup **with no product** ("Remember
    This Barcode", `barcodeRemember`, unchanged copy). The old separate personal
    `barcodeEditSaved` button moved into the card, so its identifier stays unique.
  - The camera's `onScanned` logic moved unchanged into `adoptScannerCode(_:)`.
  - Camera `onCorrect`: calls `adoptScannerCode(completed)` straight away, before the camera
    closes. The field therefore holds the camera's exact code even if another code was typed
    earlier; `keepsScannerLookup` stops `onChange(of: code)` from cancelling the result. It
    then records `correctAfterScanner`. The cover's `onDismiss` (renamed
    `openRequestedAfterScanner`) opens `rememberTarget` for that code only if
    `rememberableCode == target` (the same guard). The review path is unchanged.
  - Saving, cancelling and removing use the existing `personalLabelChanged`: saving runs a
    local re-lookup that shows the new personal result and does not touch the diary. Cancel
    makes no callback, so the old product stays. Removing shows the existing status and does
    not look the code up again online.

## Checks
- Manual source review of the diff (call sites, trailing-closure matching, `.plain` buttons
  inside the Form row, `LocalizedStringKey` copy, lines ≤ 100 cols for all new lines): done.
- `xcrun swift-format lint` on the three files: NOT RUN (the sandbox refused the command).
- UNTESTED: `python3 scripts/lint_foundation.py` (not in this slim checkout), Xcode build,
  unit/UI tests, simulator. By instruction, the lead runs these.

## Decisions and open questions
- A found catalog result no longer shows the separate `barcodeRemember` section. Its
  correction is `barcodeCorrect` in the card. Any existing UI test that taps `barcodeRemember`
  after a *found* product must switch to `barcodeCorrect` (or `scanResultCorrect` after the
  camera fixture). `barcodeRemember` remains for the not-found/offline/permission miss.
- The camera fixture (`--barcode-fixture --scanner-result-fixture`, code 012345678905) should
  show `scanResultCorrect`. After tapping it, the lookup form should hold `012345678905`, then
  `personalBarcodeCode` should show that code in the form.
- If `rememberableCode` no longer matches when the camera closes (it should not happen), the
  form is not opened, rather than opening for another code.

## Findings outside my paths
- None.
