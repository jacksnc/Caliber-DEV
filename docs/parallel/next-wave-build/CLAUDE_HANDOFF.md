# Claude handoff — next-wave-build/wave-cooked-batches — 2026-11-28

- Seed: 0853c86   Branch: claude/wave-cooked-batches   Head: see `git log -1` (this commit)
- Status: done (all Swift is UNTESTED; see Checks)

## Changed
- `Caliber (DEV)/Models/CookedRecipeBatch.swift`: new `@Model CookedRecipeBatch` (the only new
  entity) plus the `CookedBatchBasis` enum (`cookedGrams` | `portions`). Freezes recipe ID (plain
  UUID, not a relationship), recipe name, basis and basis total, and whole-batch kcal/P/C/F when
  the batch starts. Stores `sharedAmount`, `discardedAmount` and a reversible `finishedAt`.
  `perUnit` divides each whole-batch macro by the basis total.
- `Caliber (DEV)/Models/DiaryEntry.swift`: adds `cookedBatchID: UUID? = nil`, which defaults to
  nil so older rows need only a lightweight migration. When it is set, `quantity` is the amount
  taken in the batch's units.
- `Caliber (DEV)/Services/CookedRecipeBatchEditor.swift`: `start`, `log`, `record`
  (shared/discarded), `setFinished`, `usage`, and `validateQuantityChange`. Eaten is always
  derived as the sum of the linked `DiaryEntry.quantity` values, so diary edits and deletions
  update the batch with no second counter. Each write validates first, then on a save failure
  undoes only its own change. It never calls `context.rollback()`.
- `Caliber (DEV)/Utilities/DiaryEntryEditor.swift`: one bounded call to
  `validateQuantityChange` before the edit. The link lives on the entry, so the food copy and
  macro edits keep it. Lowering a serving, or editing one whose batch is gone, is always allowed.
- `Caliber (DEV)/Views/MyMeals/CookedRecipeBatchesView.swift`: batch list (Active and Finished),
  batch detail, and the Start Batch sheet.
  - Detail: amount left, eaten, shared and discarded; a red notice when existing use is over the
    batch; the reviewed kcal and macros with "Leaves N" before Add to Diary; meal and date
    pickers; shared/discarded correction; the list of linked servings; Finish or Reopen.
  - Start sheet: the user enters the cooked weight or portion count. It is never prefilled
    from the recipe's saved yield.
- `Caliber (DEV)/Views/MyMeals/MyMealsView.swift`: adds a "Cooked Batches" row whenever any
  batch exists, independent of whether its recipe still exists, and a leading-swipe and
  context-menu "Start Batch" on each saved recipe.
- `Caliber (DEV)Tests/CookedRecipeBatchTests.swift`: 9 Swift Testing tests.
  - Exact gram and portion scaling.
  - Frozen provenance.
  - Recipe edits and deletion leave the batch intact.
  - Two batches from one recipe stay independent.
  - Invalid and over-use rejection.
  - Diary edit and delete reconciliation.
  - Legacy-excess handling.
  - Rollback that keeps unrelated pending work.
  - A recipe needing review is rejected.

## Logging model
`log` creates one independent `FoodItem` snapshot for one gram or one portion, named after the
frozen recipe name, with servingDescription such as "1 g cooked · 880 g batch started Nov 28,
2026". Its entry has `quantity = amount` and `cookedBatchID = batch.id`.

Example: an 880 g batch with a 220 g serving gives an entry with quantity 220 and kcal of
(total/880)×220. The 660 g left comes from 880 − Σ linked quantities − shared − discarded.

## Checks
- `python3 scripts/lint_foundation.py`: NOT RUN. The script is absent from this sparse worktree.
- `xcrun swiftc -parse` on the changed files: NOT RUN. The sandbox denied it.
- UNTESTED: the Swift compile, `CookedRecipeBatchTests`, the existing suites (for example
  `RecipePersistenceTests` and the DiaryEntryEditor tests), and the UI. The task said not to
  run xcodebuild, simulator or `scripts/test_ios.py`. I reviewed the code by hand only.

## Decisions and open questions
- **Lead action: register `CookedRecipeBatch.self`** in the app's shared schema
  (`Caliber__DEV_App.swift` / wherever the live `Schema` is built). The tests build their own
  schema of the 15 legacy types plus `CookedRecipeBatch`.
- One new entity only. The batch link is a plain `UUID?` on `DiaryEntry`, not a relationship.
  Deleting a batch or a recipe never cascades into the diary, and the existing
  `LegacyRestoreRehearsal.schema` needs no new type to load `DiaryEntry`.
- Over-use rules:
  - New logs, shared/discarded increases, and diary quantity increases past the batch are
    rejected with `CookedBatchError.overUse(available:unit:)`.
  - Decreases are always allowed, so excess from older or out-of-band edits can be corrected.
  - Excess is shown as "Over by N" in the list and as a red note in the detail view.
  - The tolerance is relative, 1e-9 of the batch total.
- A finished batch rejects logging until it is reopened. I did not add batch deletion, to keep
  rollback simple. Finish or Reopen is the archive path.
- `DiaryRepeatLogger` copies of a batch serving are not linked, because a repeat is not taken
  from the batch. They keep the per-gram snapshot × quantity, so their nutrition is still
  exact. Please confirm this is acceptable.
- Possible UX gap: the "Cooked Batches" row appears only after the first batch exists. The
  first batch is started by swiping right on, or long-pressing, a recipe.

## Findings outside my paths
- `Caliber (DEV)/Services/LegacySnapshotAdapter.swift` and `LegacyRestoreRehearsal.swift`
  (owner: Codex/lead) do not capture `DiaryEntry.cookedBatchID` or `CookedRecipeBatch` rows. An
  archive and restore would drop batch state and links. The diary nutrition would be unaffected.
  If the archive must cover batches, add a versioned DiaryEntry field only when it is non-nil,
  following the SavedMeal `payloadVersion` pattern, plus a `CookedRecipeBatch` layout.
- `Caliber (DEV)/Views/Diary/EditDiaryEntryView.swift` already shows
  `error.localizedDescription`, so the over-use message reaches the user. Its per-serving
  fields will show per-gram values for gram batches. This is correct but may look small to
  users.
