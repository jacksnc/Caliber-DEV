# Claude handoff — diary-date-navigation/diary-date-review — 2026-11-29

- Seed: b4e6b56   Branch: claude/diary-date-review   Head: (this commit)
- Status: done (read-only review; no app sources edited)

## Changed
- docs/parallel/diary-date-navigation/CLAUDE_HANDOFF.md: this review.

## Checks
- Read: TodayStreakHeader.swift, RootTabView.swift, CaliberWidgetNavigation.swift,
  DiaryView.swift, CopyDiaryView.swift, plus DiaryDay.swift, DiaryRepeatLogger.swift,
  TodayFoundationView.swift (the `day` source), ThemeIntegrationUITests.swift:176.
- UNTESTED: no lint, `swift test`, xcodebuild, simulator or `scripts/test_ios.py` were run
  (review only; the lead runs native checks).

## Findings (ranked)

1. **Stale `referenceDate` can move a tapped past day to today (DiaryView.swift:144-150, 152-164).**
   `refreshDay()` advances `selectedDate` to now when the selection is the same day as
   `referenceDate` and the day has changed. If the Fuel tab's `referenceDate` is from
   yesterday (no scene/day notification reached it yet) and the strip asks for yesterday,
   the next `refreshDay` moves the person to today. When applying a date request, also set
   `referenceDate = .now` (and do it for the existing `selectedDate = .now` path). This also
   fixes `diaryReviewControl` (line 190), which hides the review menu for "future" days
   compared against a stale `referenceDate`.

2. **Keep date requests on the draft guards.** Send the date through the existing
   `applyWidgetRequest` gates (`canHandleWidgetRequest`, `!hasOpenEditor`,
   `!showsNutritionDetails`, `navigationPath.count <= 1`). Only replace
   `selectedDate = .now` with the requested day. Do not copy the special-case `addFood`
   clearing (line 155) for dates. Suggested model: add
   `case diaryDay(Date)` to `CaliberWidgetDestination` (or a sibling request) but
   **never parse it in `init(url:)`**. Widget URLs stay `.fuel`/`.addFood` only, so no
   external link can pick a date.
   - Edge: if Fuel has a pushed path deeper than 1 (Library → Search), a strip tap switches
     to Fuel but the date waits until the person pops back, and then the day changes under
     them. That matches the widget rule and keeps drafts, so I recommend keeping it, but
     decide on purpose. The alternative (popping) can discard typed search or review state.
   - `pendingWidgetDestination` has one slot. A later widget URL replaces a pending date tap
     (and the other way round). That is fine; last intent wins.
   - Today-side blockers: TodayStreakHeader's settings sheet already uses
     `.defersExternalWidgetNavigation()`. The strip can't be tapped while that sheet is up,
     so no change is needed there.

3. **Copy to Today: the destination is fixed when the request is made (CopyDiaryView.swift:30).**
   `DiaryCopyRequest(date: .now, meal: nil, sourceDate: selectedDate)` is correct. But if the
   sheet stays open past midnight, Save writes to the previous day while the button said
   "Today". The "Add To" row does show the date (line 65), which partly covers this. Either
   recompute the destination at save when it was "today", or accept it and keep the visible
   date. Show the action only when `selectedDate` is before today and that day has entries.
   For today it duplicates "Copy a Day" within the same day; leave future days out. Don't
   auto-jump the diary after copying. `DiaryRepeatLogger.copy` already makes independent
   rows and leaves the source untouched, which fits "keep historical records".

4. **Midnight and the local calendar for the rolling strip (TodayStreakHeader.swift:128-141).**
   Build the days as `calendar.date(byAdding: .day, value: -6...0, to: calendar.startOfDay(for: day))`
   with the environment `calendar`, not 86 400 s steps. That keeps DST days right, and
   DiaryView filters with the same `\.calendar` and `timeZone` (lines 50, 235). `day` already
   refreshes on `NSCalendarDayChanged`, scene active and time-zone change
   (TodayFoundationView.swift:68-75). Pass `startOfDay`. Filtering uses `isDate(inSameDayAs:)`,
   so any instant in the day works. A rolling window removes the `.future` state from
   the strip, so update the copy: the "This Week" heading (line 107) and the settings
   footer "The week still shows…" (line 76) should say something like "Last 7 Days".

5. **Accessibility for tappable cells (TodayStreakHeader.swift:146-177).**
   - Make each cell a `Button` (`.plain`) with the existing label (weekday, month, day) and
     value (status), plus a hint such as "Opens this day in the Fuel diary". Keep
     `.isSelected` for today only if it really marks "today", or replace it with a
     "Today" prefix on the label.
   - The cells are about 56–60 pt tall. On a 320 pt-wide device with 7 columns, the width is
     close to 44 pt. Give the button `.frame(minHeight: 44)` and `.contentShape`.
     AX sizes already drop to 4 columns.
   - The identifiers aren't unique (`todayNutritionWeekDay` repeats). Keep
     `todayNutritionWeekCurrentDay`, which ThemeIntegrationUITests.swift:176 reads by value.
     Add a stable per-offset id (e.g. `todayDiaryDay-<offset>`, where -6…0 means days before
     today) so tests can tap "yesterday".
   - The grid keeps `.accessibilityElement(children: .contain)`, so swipe order stays
     oldest to today.

## Regression to test (highest value)
UI test: log a food on yesterday (seed or copy), stay on Today, tap `todayDiaryDay--1`.
Expect the Fuel tab selected, `diaryDate` showing yesterday and the entry visible. Then
background and foreground the app (or post `NSCalendarDayChanged`) and assert the diary
**still** shows yesterday (finding 1). A smaller unit option: a `DiaryDay.refreshSelection`
test with selection = yesterday and previousNow = now (after the fix) returns yesterday.
A second test to have: open Add Food from the Fuel diary, type a quantity, then trigger a
strip or widget request. The sheet and typed value must survive.

## Decisions and open questions
- Retention: nothing here deletes or prunes history. The copy path only inserts.
  No retention policy is assumed.
- Choose whether a strip tap while Fuel is pushed deeper than 1 waits (recommended) or pops.

## Findings outside my paths
- None beyond the above. No secrets or nutrition math touched. FUEL-13 not involved.
