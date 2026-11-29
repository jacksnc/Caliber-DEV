# Claude handoff — lifter-workflows/lifter-restaurant-orders — 2026-11-28

- Seed: f0001a3   Branch: claude/lifter-restaurant-orders   Head: 1b4ad16 (feature) + this handoff commit
- Status: done (code complete; nothing compiled or run, see UNTESTED)

Feature 3 of `docs/parallel/feature-discovery/PRODUCT_DISCOVERY.md`: save an exact
build-your-own restaurant order and reopen it from My Meals.

## Changed
- `Caliber (DEV)/Models/SavedRestaurantOrder.swift` (new):
  - `@Model SavedRestaurantOrder` stores: `id`, `name`, `templateID` (a plain UUID,
    **not** a relationship, so a template removal can't cascade into orders),
    `templateName`, `restaurantName?`, `quantity`, `selectionsData`
    (JSON `[SavedRestaurantOrderSelection]`), optional `customCalories/Protein/Carbs/Fat`,
    `createdAt`, `updatedAt`. Every stored property has a default value.
  - `SavedRestaurantOrderSelection` (Codable): category/option IDs, plus the name and
    macros at save time and the `supportsDouble`/`isDoubled` flags. The IDs restore the
    choice. The snapshot is used only to detect a revision; it is never used as nutrition.
  - `SavedRestaurantOrderDraft`, `SavedRestaurantOrderIssue` (with `message(locale:)`),
    `SavedRestaurantOrderReview`.
  - `@MainActor SavedRestaurantOrderEditor`: `validated`, `create`, `update`, `delete`.
    Each takes an injectable `persist` closure and rolls back on failure (create removes
    the inserted order, update restores the exact stored bytes, delete re-inserts the
    order). None of them touch `DiaryEntry` or `FoodItem`.
- `Caliber (DEV)/ViewModels/BuildYourOwnViewModel.swift`: adds `orderSelections` (the
  current state exported in builder order) and `restore(_:) -> SavedRestaurantOrderReview`.
  Restore looks each option up by ID anywhere in the template and applies the existing
  `select`/`allowsDouble` rules. It reports these issues:
  - Option removed (with its category, as the place to pick a replacement)
  - Option changed (name or any macro)
  - Template renamed
  - Double no longer offered (the option is restored at a regular portion)
  - Extra choice dropped (a step changed from multiple choice to single)
  - New required step left empty (not reported again when a removal already explains it)
  - Unreadable data
  - Invalid quantity (set to 1)

  Any issue, or an invalid stored adjustment, clears the saved macro adjustment
  (`customNutritionCleared`, which shows the old values for reference). It is never
  silently reused.
- `Caliber (DEV)/Views/Restaurants/BuildYourOwnView.swift`:
  - The init gains one explicit parameter, `restoring order: SavedRestaurantOrder? = nil`.
    Existing call sites (`RestaurantDetailView`, the preview) are unchanged. Meal and date
    always come from the caller.
  - When the menu has changed, a "Review …" section at the top lists the issues. "Add to
    Diary" and the order save buttons stay disabled until the user taps "I've Reviewed
    These Changes".
  - A new "Saved Order" section at the bottom shows either "Save as Order", or "Save
    Changes to Order" plus "Save as New Order". Both go through a name alert. Saving
    never logs food.
  - Builder edits stay transient until the user saves explicitly. Logging leaves the
    order unchanged.
  - The restored quantity and adjustment fields are pre-filled in `init`, so the
    `MacroOverrideSection` toggle doesn't reset them. `onAppear` then re-formats them
    once with the environment locale.
  - The preview container now includes `SavedRestaurantOrder`.
- `Caliber (DEV)/Views/MyMeals/MyMealsView.swift`:
  - Adds an `@Query` of orders and a "Saved Restaurant Orders" section (shown only when
    orders exist). Each row shows the name, restaurant · template, × quantity when not 1,
    and the choice summary.
  - Swipe to Remove asks for confirmation ("Meals already logged in your diary stay
    unchanged").
  - A private `SavedRestaurantOrderDestination` finds the template with a `#Predicate`
    on `templateID` and opens `BuildYourOwnView(…, mealType:, date:, restoring:)`. If the
    template is gone, it shows "Menu No Longer Available", the saved choices, and a
    Remove button. It does not guess at a replacement menu.
  - The recipe list and its empty state are unchanged.
- `Caliber (DEV)Tests/SavedRestaurantOrderTests.swift` (new, Swift Testing, 26 tests):
  - Round trip through a fresh context, including exact fractional values
  - Saving does not log
  - Swaps stay a draft until saved
  - Update, create and delete, each with rollback on a failed save
  - Removal keeps diary entries
  - Validation
  - Removed optional and required options; a replacement makes `canAdd` true
  - New required step; an option moved to another step restores by ID
  - Unreadable data; changed nutrition; renames; re-saving clears the review
  - Unsupported doubles, from a revision or from tampered data, and draft rejection
  - A step changed from multiple to single choice
  - Locale-safe amounts (de_DE); invalid stored quantity

## Checks
- UNTESTED: `xcodebuild`, simulator, `scripts/test_ios.py`. Not allowed in this batch.
- UNTESTED: `SavedRestaurantOrderTests` and the existing `BuildYourOwnTests`. They need
  the Xcode test target. The new tests build their own in-memory `Schema` with
  `SavedRestaurantOrder` and its related models; they do not use the app schema.
- UNTESTED: `python3 scripts/lint_foundation.py`. `scripts/` is absent from this sparse
  checkout.
- UNTESTED: `xcrun swiftc -parse`. The sandbox refused it, so nothing in this change has
  been compiled. The code was checked only by reading it.

## Decisions and open questions
- **Codex must register `SavedRestaurantOrder.self` in the shared app `Schema`.** That
  includes `LegacyRestoreRehearsal.schema` and the legacy snapshot adapters if they
  enumerate entities, plus `docs/MIGRATIONS.md`. Until then, `MyMealsView`'s `@Query`
  will fail at runtime. This is an additive new entity with all defaults.
- Selections are stored as JSON `Data`, not a SwiftData composite or relationship. That
  avoids composite-attribute quirks and keeps orders independent of catalog deletes.
- Menu revision is detected per selected option: name or macros differ from the saved
  snapshot. Changes to options the user didn't pick do not trigger a review. A template
  rename does trigger one, and conservatively clears a saved adjustment. Relax this if
  the owner prefers.
- The review acknowledgement only gates logging and saving for this screen visit. After
  a successful save the snapshots match the current menu, so the review section goes
  away.
- Changing ingredients still turns off the macro adjustment (existing builder rule). A
  re-save after a swap therefore stores no adjustment unless the user enters one again.
- `MacroOverrideSection`'s footer says changes apply "only to this diary entry". When
  the user saves an order, the adjustment is stored in the order too. The Saved Order
  footer and the alert explain this. Consider adjusting the shared footer copy (not
  my path).
- The PortionImpactSection is not referenced, per the task. Insert it where you see fit,
  e.g. after the Diary Total section.
- The supplementary `CLAUDE_RESTAURANT_HANDOFF.md` was not created. Nothing in the
  delegation skill calls for it, so everything is in this file.

## Findings outside my paths
- `MacroOverrideSection` footer copy (see above). Suggested owner: Codex.
- None others found.
