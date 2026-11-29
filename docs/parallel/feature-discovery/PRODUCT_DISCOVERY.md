# Product discovery for lifters who track macros

November 28, 2026

Caliber can answer two questions with the logs people already keep. “What changes if I eat this portion?” is a decision they make today. “What did I log on other days I did this lift?” connects the food diary to their strength history. Build the first as a small logging improvement and test the second as the signature feature.

## 1. See what a portion leaves for the day

**User job.** Scan a bottle or find a food at dinner, change the portion, and see the effect on today's remaining macros before saving. A current MyFitnessPal forum request describes scanning while choosing what to buy, then checking the diary or adding and deleting a test entry. This is direct, anecdotal evidence of friction. MyFitnessPal also advertises meal planning, and its team describes a Coach beta that can answer questions about remaining calories. The opportunity is making a portion-specific decision inside Caliber's existing review screen. [User request](https://community.myfitnesspal.com/en/discussion/10965549/show-the-impact-on-remaining-daily-goals-before-logging-a-food) · [App Store listing](https://apps.apple.com/us/app/myfitnesspal-calorie-counter/id341232718) · [Coach announcement](https://community.myfitnesspal.com/en/discussion/10959863/heres-everything-thats-new-at-myfitnesspal)

**First slice.** Put an “If you log this” section directly below the existing nutrition totals in the packaged-food review. Use the same final values that Save uses, including adjusted servings and personal edits. Per macro, show the balance now and the balance after. Example with fictional data: 42 g protein left now, 16 g left after this 26 g serving. Clearly label a result above goal. The preview uses the selected date and valid goals, follows the current number-free gate, and saves only through the existing action. Try a barcode and a searched product offline. Extend to saved meals and reviewed restaurant builds if the first pass helps.

**Test.** Give six people who log macros a choice of two portions from one package in the current and prototype flows. Ask which leaves the amount they intended and what has been logged. Advance if at least five can explain the new balance without saving a test meal. Record task time, taps and confusion. Ship behind the usual beta review with compact text, VoiceOver and existing safety gates covered.

## 2. Compare two days you trained the same lift

**User job.** After finishing a workout, look back at the same exercise on another day and see working sets alongside the food you already logged. MacroFactor documents separate Nutrition and Workouts apps with shared measurements. Fuelin builds nutrition plans around workouts, and Muscles advertises correlations between macro intake and training. The specific bet here is a strength-first, side-by-side look at the source lifting and diary entries. The existence of adjacent products supports exploring the workflow, while interest in this exact card remains a beta question. [MacroFactor Workouts listing](https://apps.apple.com/us/app/macrofactor-workouts-tracker/id6737156524) · [MacroFactor integration](https://help.macrofactorapp.com/en/articles/381-how-does-macrofactor-workouts-integrate-with-macrofactor-nutrition) · [Fuelin App Store listing](https://apps.apple.com/us/app/fuelin-performance-nutrition/id1579806995) · [Muscles App Store listing](https://apps.apple.com/us/app/calorie-tracker-gym-muscles/id6449750375)

**First slice.** Open the comparison from a completed workout for one load-and-reps exercise. Default to the previous completed session for the same exercise, gym and weight-and-reps metric, and allow the user to select another eligible session. Show completed working sets with weight and reps, plus daily logged energy and macros. Example: bench press at 185 lb × 6 on Tuesday and 185 lb × 7 on Friday, with a dated diary link under each. Optional same-date weight stays in the follow-up slice. The workout model has stable exercise IDs, completed sets and metric and kind metadata. The diary has a selected logging date and meal slot without a reliable meal time or a declaration that a day is complete. Use local dates, display “Daily food logged” or “No food logged,” give the user the source entries, and suppress nutrition numbers under existing gates. Keep the view descriptive and avoid interpreting a two-session difference as the effect of a meal.

**Test.** Give strength trainees two comparable sessions with food logs. Ask them to find their previous sets and explain the comparison. Then replace one day with an empty diary and ask them to identify what is missing. Test on their own logs afterward. Advance if at least five of six understand the date and missing-data labels and at least three choose to reopen it after another repeated lift. Consider moving it to Today or adding a 4-week review only after that signal.

## 3. Save my exact restaurant order

**User job.** Reopen a usual order with its actual options, preview today's balances, and adjust a side or protein portion in place. This follows the owner's original request for customizable restaurant meals. Try it with a narrow menu or a user's own entries.

**First slice.** Add “Save this order” to an existing supported builder and reopen it from My Meals with the selections and portion choices intact. Builder log snapshots currently preserve totals and give the food a readable name. Restore from stored option IDs and portion settings, with a deliberate review when a menu option disappears or the source revision changes. Past diary entries stay tied to what was logged. Test a repeat order and a single swap with personal or reuse-reviewed menu data.

**Test.** Time reconstructing the same order today versus reopening and changing it. Ask whether users would save a second order themselves. Keep this behind the first two until reuse merits the extra persistence and menu versioning.

## 4. Choose a training-day plan before the workout

Claude proposed separate targets for lifting and rest days tied to training history. A useful prototype lets the user pick their own saved plan in the morning and checks it alongside what actually happened. A postponed session leaves both the chosen plan and the workout record intelligible. MacroFactor already offers shifting calories to days such as scheduled workout days, so test the value of seeing the chosen plan alongside actual sessions before adding a second target system. Caliber already tracks optional streaks and publishes opt-in goal comparisons, so per-date target behavior has to agree across Today, Diary, streaks and widgets. [MacroFactor listing](https://apps.apple.com/us/app/macrofactor-macro-tracker/id1553503471) · [Calorie shifting documentation](https://help.macrofactorapp.com/en/articles/34-what-are-the-different-program-options-in-coached-mode)

Test a schedule change and a past-day review in a prototype. Defer changing targets automatically when a workout is marked complete. Claude also identified a possible meal-timing view and a saved-meal shortlist for remaining macros. The current add and edit screens let people choose a date without confirming when they ate. Timing analysis requires explicit meal-time input. Saved-meal suggestions can follow once the portion preview demonstrates value.

## Beta sequence

1. Run the exact current build on iPhone for offline barcode lookup, food save, widgets and Health permission flows as part of closing the internal beta baseline.
2. Prototype the portion impact on the existing review sheet and the lift comparison in workout history. Claude can review the states and independently own fixture/test coverage in its worktree while Codex owns both feature contracts and integration.
3. Run the small user tasks above and use the results to decide whether the signature card belongs in Today, Train or Progress.

The concepts are proposals. Public comments and competitor documentation motivated the tests. Caliber beta behavior and repeat usage are still to be measured.
