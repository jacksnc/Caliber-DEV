# Caliber’s next wave

November 28, 2026

The four lifter workflows established useful pieces in Fuel and Train. The next feature should use them to help someone decide what to do when a real day changes. Start with one meal swap, then use beta behavior to prioritize meal-prep inventory and training review.

## 1. Dinner Swap

Turn one saved recipe or restaurant order into today's planned dinner. If plans change, choose one alternative and compare the two portions side by side. For example, compare the recipe you planned to cook with your usual takeout order. Each comparison starts with the same saved diary totals and adds one candidate. Today labels the selected meal as planned. Confirming the meal creates its diary entry.

Start with today, one meal slot, and candidates the user picks from their saved meals and reviewed restaurant builds. Use the existing final portion review values and the same daily target source for both options. The separately pinned lifting or rest plan can remain visible in its own comparison. Use source snapshots and show a review prompt when a restaurant build changes. MacrosFirst already offers meal-level macro goals and automatic serving suggestions. Caliber's specific bet is that a familiar order and a familiar home meal are worth comparing in the same flow. [MacrosFirst App Store listing](https://apps.apple.com/us/app/macrosfirst-macro-tracker/id1253012487)

**Beta test.** Ask six lifters to handle a fictional last-minute dinner change. Prototype success means five can choose the alternate meal and explain which numbers came from their diary, within 30 seconds. Across a week, observe whether they use the feature again when a real plan changes.

## 2. Batch Counter

Start a batch from a saved recipe, record the measured cooked yield or number of portions, and log from that batch throughout the week. A measured 880 g batch with a logged 220 g serving shows 660 g remaining in the batch. The amount left also reflects portions the user explicitly marks as shared or discarded. Retain the recipe version and quantity basis used for each batch.

Caliber already logs measured cooked grams and preserves the portions recorded in old diary entries. The new part is knowing which batch a serving came from and what's still available. Cronometer already scales nutrition from the cooked recipe weight. Meal preppers also describe weighing and tracking a single batch across separate portions. [Cronometer cooked recipe weight](https://support.cronometer.com/hc/en-us/articles/4406291608724-Set-Cooked-Recipe-Weight) · [Meal-prep discussion](https://www.reddit.com/r/mealprep/comments/1u0w5sk/how_do_you_track_calories_when_meal_prepping/)

**Beta test.** Start with one batch and a quick action from My Meals. Verify serving edits and deletions adjust the right batch. Watch whether meal preppers log the second and third servings more easily and can explain what is left after sharing.

## 3. Repeat a prior training day's meal, then review a training block

Claude's smallest cross-module slice is to pull one meal from an earlier
matched session into a review for the chosen date. For example, after bench
press, open the last finished session and choose the dinner logged that day.
`DiaryCopyRequest` already accepts a source date and a destination. Its review
can skip items and choose a meal slot. Portion changes require the normal
food editor. In a Dinner Swap prototype, the earlier meal can also be a draft
candidate. Link the dated entries and make confirmation explicit so repeated
taps and two sessions on one day cannot silently double-log a meal.

Choose one focus lift and a date range. Review matched sessions from the same gym, their working sets, diary coverage and a short note the user adds to the block. A lifter could record “early mornings” when starting a stretch of sessions and later see which sessions took place, what they logged, and how their sets progressed. The review links the logs behind every number and lets the user choose a session to repeat.

Caliber already compares two workouts and their dated food logs. The new job is comparing a stretch of intentional training with the previous stretch and remembering the context. MacroFactor already compares workout cycles and exposes nutrition averages. Start with one named block and show raw observations, including missing days. [MacroFactor Workouts listing](https://apps.apple.com/us/app/macrofactor-workouts-tracker/id6737156524) · [Workout cycle comparison](https://help.macrofactorapp.com/en/articles/275-getting-to-know-your-workouts-dashboard) · [Weekly nutrition averages](https://help.macrofactorapp.com/en/articles/18-view-weekly-nutrition-averages)

**Beta test.** First observe whether lifters choose to reuse an earlier meal on two separate workout days. For the fuller block, ask them to explain one change using their own logs and find the sets behind it. Follow up to see whether they returned to the block or repeated a session.

## Small reliability win. Remember this barcode.

A missing or wrong product can open the label-reading flow with the scanned code attached. After the user confirms the serving and label values, offer to remember that exact package on this device. A later scan finds the personal entry first and identifies it as such. Saved diary entries retain the nutrition the user originally logged. This directly addresses repeat scans after a miss like the reported Fairlife bottle. Caliber already has on-device label reading and editable food reviews. The proposed work connects those to explicit per-code personal records.

**Beta test.** Record a fictional missing product, relaunch offline, scan again, and confirm that the correct personal serving opens. Check exact barcode matching, replacement and removal.

## Suggested order

1. Run the four existing lifter workflows on a signed build from the current source.
2. Prototype Dinner Swap with fictional food data and review it with lifters.
3. Build the barcode rescue as a separate, smaller workstream. Test Batch Counter with meal preppers before extending to multiple batches.
4. Try the earlier-session meal action through the existing copy review. Prototype the fuller Training Block Review after beta users have several weeks of sessions. Restaurant, recipe and diary data reuse existing local sources throughout.

These are proposals. Public evidence establishes the workflow overlap and points to specific pain, while repeat usage in Caliber remains to be measured.
