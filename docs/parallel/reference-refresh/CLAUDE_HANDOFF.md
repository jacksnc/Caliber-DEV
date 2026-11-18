# Claude handoff — reference-refresh/reference-refresh-review — 2026-11-18

- Seed: 1829abfcd49e4a8e4898adc512f342472fbbb53f   Branch: claude/reference-refresh-review   Head: (this commit)
- Status: done (read-only source review; no app or test edits)

Scope: `TodayFoundationView.swift`, `FoodSearchView.swift` and
`FoodEntryPass2Components.swift` as changed by 1829abf, plus the UI tests that
reference their identifiers. Line numbers are at the seed.

## Findings (most severe first)

### 1. Food search no longer shows the destination date; past/future logging is silent
- `Caliber (DEV)/Views/Diary/FoodEntryPass2Components.swift:403-421`: `body` dropped
  `contextHeader` (still defined at 423-448, now dead), which held the
  "Logging to <meal> · <date>" summary (`foodEntryContextSummary`) and
  `FoodEntryV2DateBadge` ("Past date" / "Future date").
- `FoodSearchView.swift:161` titles the screen with the meal only.
- Result: opened from Fuel with a past or future `selectedDate` (`DiaryView.swift:119`),
  nothing on the search screen tells the person which day they are logging to. The
  date is still passed correctly to every route, so this is a visibility problem, not
  a data problem.
- Tests this breaks: `DiaryV2UITests.swift:73`, `FoodEntryPass2UITests.swift:153`,
  `:376-383` (expects the "Future date" text and the summary), `:415`,
  `ResponsiveLayoutUITests.swift:185, 193, 226`.
- Fix: put back at least `FoodEntryV2DateBadge(date:)` next to the picker, and keep a
  text element with id `foodEntryContextSummary`. It can be visually hidden, or it can
  be the picker's row label, e.g. "Logging to Breakfast · Wed, Nov 15". Another option
  is a date subtitle in the title, `.navigationSubtitle` or a principal toolbar item,
  shown when the date is not today. Then update the tests.

### 2. Meal pills replaced by an unidentified Picker; UI tests that tap them fail
- `FoodEntryPass2Components.swift:405-417`: the new `Picker("Select a Meal", …)` has no
  accessibility identifier. `mealDestinationGrid` (450-508, now dead) carried
  `foodEntryMeal-<meal>`.
- Tests this breaks: `FoodEntryPass2UITests.swift:419-425` and
  `ResponsiveLayoutUITests.swift:182-183` (`app.buttons["foodEntryMeal-dinner"]`).
- Retention itself is fine. The binding writes `selectedMealType`, every route, sheet
  and NavigationLink reads `selectedMealType` (`FoodSearchView.swift:208, 212, 362, 379,
  395, 469-480, 545, 573, 623, 649, 670, 699`), and `onChange(of: mealType)` (172) only
  fires when the parent changes.
- Fix: add `.accessibilityIdentifier("foodEntryMealPicker")` and rewrite the two tests
  to open the menu and pick "Dinner". Also add `.pickerStyle(.menu)` so the style does
  not depend on the container.

### 3. Four-column capture grid clips the shortcut titles at default text size
- `FoodEntryPass2Components.swift:513`: at text sizes below `.xLarge` (including the
  default `.large`) the grid uses 4 columns. Each tile is still the horizontal
  icon + `.bodyStrong` title with 12 pt side padding and 8 pt spacing (`shortcutTile`,
  591-605), with `.fixedSize(horizontal: false, vertical: true)` on the title.
- Rough budget on iPhone SE: about 335 pt row, minus 32 pt card padding, minus 3 × 8 pt
  gaps, divided by 4, is about 70 pt per tile. After padding and the icon, the title
  gets about 16-20 pt. On iPhone 17 it gets about 22-26 pt. "Barcode" and "Manual" in
  semibold body need about 60-70 pt, so they break into fragments or truncate. A
  `.textClipped` audit should flag this.
- Fix: in the 4-column case, stack the icon above a `.footnote` title with
  `HeliosTokens.space(1)` padding, as the old pills did, and keep `minHeight: 48`.
  Otherwise keep 2 columns until the tile is wide enough, for example with a
  `ViewThatFits` that tries 4 columns and falls back to 2.

### 4. The Left/Eaten switch on the Today Fuel card does nothing visible
- `TodayFoundationView.swift:283` calls `header(hasGoal:)`, which shows `modeSwitch`
  (514-524) whenever a calorie goal exists. The new `balanceCard` (302-326) always shows
  eaten, "of goal" and "left/above", and never reads `showsLeft`.
- `showsLeft` only changes `figure()`, which now runs only in the details sheet. That
  sheet has its own `modeSwitch` (448). On Today, the chips just move the checkmark.
- Fix: call `header(hasGoal: false)` (or drop the switch) on the summary card. The other
  option is to have `balanceCard` honour `showsLeft`, putting left/over first when it
  is on.

### 5. Fuel balance cards lost their spoken values, hint and localization
- `TodayFoundationView.swift:302-326`: unlike the old `legendButton` (423-426), the cards
  have no `.accessibilityLabel`, `.accessibilityValue` or `.accessibilityHint`.
  VoiceOver reads the visible text with abbreviations, e.g. "Protein, 142 g, of 180 · 38
  g left", where it used to say "grams of protein" through `spokenUnit`.
  `TodayInfoCardPagerUITests.swift:69-70` asserts the value
  `"142 g eaten, 180 g goal"` on `todayFuelOverview-protein` and will fail.
- `tabBalance` (328-332) builds a plain `String` with hardcoded English "above"/"left",
  so it is never localized. It also says "above" where the rest of the card says
  "over". With an overage under one unit it shows "0 kcal above", which `figure()`
  deliberately avoids (582-583, "<1 … over").
- Fix:
  - On the card, add `.accessibilityLabel(Text(row.title))`.
  - Add `.accessibilityValue("\(eaten) \(row.spokenUnit) eaten, \(goal) \(row.spokenUnit) goal")`,
    or `tabValue(row)` when there is no goal.
  - Add `.accessibilityHint("Opens nutrition details")`. Keep "…and Macro Mix Score"
    for calories.
  - Build the balance text from `figure(row)`, or from a `LocalizedStringKey` with "left"
    and "over" and the `<1` rule.
  - Then reconcile the test's expected value.

### 6. The Today meal sheet does not keep its date across midnight or app resume
- `TodayFoundationView.swift:51-53` builds the sheet from the live `day` state. Lines
  58-66 set `day = .now` on `NSCalendarDayChanged`, on a time-zone change and on every
  `scenePhase == .active`.
- Scenario: someone opens Dinner at 23:50, starts a review, locks the phone and returns
  at 00:05. `day` moves to the next date, the sheet closure re-runs, and
  `FoodSearchView.date` plus the routes it then opens point at the new day. The entry
  saves to tomorrow.
- Diary protects against this with
  `DiaryDay.refreshSelection(…, hasOpenEditor:)` (`DiaryView.swift:138-144`). The
  handoff states the same rule ("Diary keeps active editors on their selected day
  across midnight").
- Fix: record the date when the meal is tapped. Use
  `@State private var logRequest: TodayMealRequest?` holding
  `(id, meal, date: day)`, set it at line 99, and present
  `FoodSearchView(mealType: request.meal, date: request.date)`. Another option is to
  skip the `day` refresh while `mealToLog != nil` and refresh on dismiss.

### 7. The Today meal sheet does not defer widget navigation
- `TodayFoundationView.swift:51-53`: this sheet does not apply
  `.defersExternalWidgetNavigation()`, and it has no `onDismiss` hand-off. Diary's
  equivalent sheet relies on its own `applyWidgetRequest` guard (`DiaryView.swift:118,
  149-153`). Today's sheet is not part of `RootTabView.widgetNavigationIsBlocked`
  (`RootTabView.swift:24-27`).
- Scenario: a Daily Nutrition widget "Add food" link arrives while a Today meal draft is
  open. RootTabView switches to Fuel and Diary tries to present its own Snack search
  sheet while Today's sheet is still up. Either the presentation fails and the request
  is lost, or the draft's context is replaced. This is PLAUSIBLE: the flow was not run.
- Fix: `NavigationStack { … }.defersExternalWidgetNavigation()` inside the sheet
  content, as on the Fuel details sheet at line 474.

### 8. A UI test expects the Train card beside Fuel, but it now sits on another deck page
- `TodayInfoCardPagerUITests.swift:117-118` expects `todayStartWorkout` after the
  details close. Since 1829abf, `TodayTrainCard` only renders on the `train` deck page
  (`TodayFoundationView.swift:172-186`; the pager draws `panel(selection)` only).
- Fix: in the test, select `todayDeck-page-train` before the assertion, or assert
  `openDemo` / a meal row instead. No app change is needed.

### 9. Minor accessibility items
- `TodayFoundationView.swift:96`: the "Meals" title is not marked as a header. Add
  `.accessibilityAddTraits(.isHeader)` or use `SectionHeader("Meals")` as `demoCard`
  does.
- `TodayFoundationView.swift:98-113`: the meal rows have no accessibility identifiers,
  and no test covers direct meal logging from Today. Add `todayLogMeal-\(meal.rawValue)`
  plus one UI test that checks the sheet title and the retained date.
- `TodayFoundationView.swift:78-82`: only colour marks the current day (accent vs.
  secondary), and a logged current day looks the same as any other logged day. Add a
  non-colour cue, such as a filled background or bold weekday, for Differentiate
  Without Color. The VoiceOver value and `.isSelected` (86-88) are already correct.
- `FoodSearchView.swift` has no Close/Cancel toolbar item when it is shown as a sheet.
  This matches the existing Diary sheet and is not new in 1829abf; noted only because
  Today now opens it as a sheet too.

## Checked and found correct
- **Number-free mode:** `RootTabView.swift:45-46` replaces the whole TabView with
  `NumberFreeHomeView` when `hideNumbers` is on. The new week strip, balance cards and
  meal rows are never built in that mode, and widget URLs are ignored there (101-103).
- **Privacy:** the week strip reads only `DiaryEntry.date`. The Stack deck page appears
  only when `stack.isEnabled` (`TodayFoundationView.swift:167-169`). `TodayDoseTile`
  still shows "Locked" with no names or amounts. Disabling Stack resets the deck page
  (55-57).
- **Meal/date hand-off on tap:** Today passes `meal` and `day` (52), and Diary passes
  `selectedDate` (`DiaryView.swift:119`). Inside search, every destination uses
  `selectedMealType` and `date`.
- **Search:** the `.task(id: query)` loaders, fuzzy fallback and list matching are
  unchanged. The prompt text and inline title were the only search changes.
- **Swipe and tap on the deck:** the pager's drag is a `simultaneousGesture` limited to
  the panel, with named page buttons, Previous/Next buttons and VoiceOver adjustable
  actions as alternatives. All of these keep a minimum height of 48 pt.

## Cleanup (not defects)
- Dead after 1829abf: `FoodEntryPass2HubCard.contextText`, `contextHeader`,
  `contextLabel` and `mealDestinationGrid`. In `TodayFuelCard`: `stackedOverview`,
  `overviewRing`, `overviewLegend` and `legendButton`.
- The idealWidth comments on `TodayWeightTile` and `TodayDoseTile` are dead too.
- The doc comment at `TodayFoundationView.swift:7-8` ("Logging starts from the floating
  + button") is out of date.

## Checks
- `git status` / `git log -3`: on `claude/reference-refresh-review` at seed 1829abf, clean.
- Source review only: read the full current files and the 1829abf diff, and grepped the
  UI tests for affected identifiers.
- UNTESTED: `xcodebuild`, simulator, `scripts/test_ios.py` and all UI tests (not allowed
  in this task). The finding 3 clipping widths are computed, not measured. Finding 7
  was not exercised at runtime. `python3 scripts/lint_foundation.py` and `swift test`
  were not run: no source changed.

## Decisions and open questions
- For finding 1, the owner should choose how the date shows in compact search: a badge
  beside the picker or a title subtitle.

## Findings outside my paths
- None beyond the UI test expectations listed above. Those test files belong to Codex.
