# Final visual pass — November 4, 2026

Branch: `codex/final-visual-pass`
Base: `codex/release-readiness` at `5c3b135`
Checkout: `/Users/jcrock/Documents/Codex/Caliber-final-visual-pass`

## Scope

The owner asked for a final visual pass across the app, incorporating useful
feature and usability feedback. Work stays in this separate checkout. The local
preview branch and its uncommitted files are untouched.

Claude Opus 5.5 and Gemini 3.8 Flash Medium each gave a read-only product
critique in their existing Caliber chats. Their advice is input, not verification:
neither model inspected this source tree or the attached QA screenshots. Codex
reviewed the current source and existing, fictional-data simulator captures.

Codex's review prompt was: “Can a first-time user see today's nutrition and
reach the meal actions quickly? Do all action names survive large text? Can a
Frost user distinguish disabled controls and navigation chrome from the page?
Are swipe pages also reachable without swiping, and are widgets still private
by default? Keep only corrections reproduced in source or QA screenshots.”

## Independent model feedback

- Claude Opus 5.5 emphasized that daily totals should lead, meal names/actions
  should remain obvious, paging needs visible/non-swipe alternatives, and Frost
  contrast must work with accessibility settings. The source already has
  48-point metric controls, swipe and button paging, and adjustable actions.
- Gemini 3.8 Flash Medium emphasized Frost separation, compact phone layouts,
  food-entry controls and lock-screen privacy. Several suggestions were generic
  or unverified in the source (new privacy blur, new menu badges, radically
  different ring layouts); those are not silently added in a finishing pass.
- Both reviews are product ideas, not runtime evidence. The reviewer's separate
  QA screenshots are synthetic/demo data.

## Confirmed findings and changes

- Frost / AX5 Add Food had a nearly invisible disabled Save label. Give the
  fixed bottom action an explicit high-contrast surface and a short reason in
  its accessibility hint; it remains disabled until all required values exist.
- Diary's `Food Library` and `Copy a Day` controls used oversized symbols at
  accessibility text sizes. Keep symbols compact while their words continue to
  scale and wrap; keep the controls labeled and at least 48 points tall.
- Frost Settings and Progress forms showed scrolling content through their
  navigation titles. Set the navigation bar to the current opaque theme surface.
- The Christmas mark's square background looked pasted onto Frost. Round only
  its presentation corners; do not edit the approved artwork or its colors.

The swipeable nutrition cards, direct metric buttons and adjustable
accessibility actions are already implemented. Nutrition widgets are opt-in;
no Progress photo/weight widget was added. The review's proposed new privacy
blur, restaurant badges, macro-entry redesign, date controls, color tags and
season-date change were not adopted without reproducible evidence and separate
scope review.

No storage, food/restaurant data, calculations, health permissions, feature
flags, widget sharing defaults, or privacy gates changed. No migration.

## Verification

- `xcodebuild build -project 'Caliber (DEV).xcodeproj' -scheme 'Caliber (DEV)' -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/caliber-final-visual-pass-derived CODE_SIGNING_ALLOWED=NO` — PASS.
- `python3 scripts/lint_foundation.py` — PASS.
- `python3 scripts/lint_dynamic_type.py --strict '/Users/jcrock/Documents/Codex/Caliber-final-visual-pass/Caliber (DEV)' '/Users/jcrock/Documents/Codex/Caliber-final-visual-pass/Packages'` — PASS, 242 files, 0 findings. Absolute paths are needed because the existing script resolves relative paths inconsistently.
- `git diff --check` — PASS.
- Focused disposable-simulator accessibility UI case, `FoodEntryPass2UITests/testGraphiteFrostAndLargestTextAuditsOnFoodEntryWorkspace` — **PASS, 1 passed / 0 failed / 0 skipped**, on iPhone 18 Pro, iOS 27.0. It exercised the Add Food flow in Graphite/Frost at default and largest accessibility text (318.854 seconds). The Frost AX5 screenshot confirms the disabled Save label is legible against its neutral surface.
- Xcode finalized `/tmp/caliber-final-visual-pass-save/Checks-final.xcresult` as Passed. It reports one existing runtime warning, `Invalid frame dimension (negative or non-finite)`. Post-test `simctl diagnose` timed out after 600 seconds; this delayed finalization but did not fail the test.

## Remaining limits

Simulator captures are not physical-device, iOS 17, VoiceOver-device, sunlight,
or battery evidence. Do not call the whole product release-ready from this
visual pass. The owner's local-preview build has not been changed or installed.
