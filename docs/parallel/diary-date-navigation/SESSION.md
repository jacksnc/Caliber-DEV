# Recent diary dates

November 29, 2026 · seed `b4e6b56`

Today displays today and the previous six civil dates, oldest first. Each date
is a button with the date and logging status spoken by accessibility. The
strip and the nutrition charts use the same calendar window. The underlying
diary still supplies historical entries and streaks.

Tapping a date presents the existing Fuel diary with that day selected. The
sheet has a Done button and holds widget navigation while it is open. It has
its own navigation stack and freshly initialized reference date. This keeps
any parked Fuel navigation intact and prevents a stale day from replacing the
selection at midnight.

On a past date with entries, Copy to Today preselects the viewed date as the
source. The reviewed destination stays as displayed if the sheet crosses
midnight. Saving adds independent diary entries through the existing copy flow.

Claude Opus 5.5 reviewed the date and copy design in `430411a`. The integrated
implementation uses a sheet in place of the proposed shared tab request.

## Reproduce

```sh
xcodebuild -project 'Caliber (DEV).xcodeproj' -scheme 'Caliber (DEV)' \
  -destination 'platform=iOS Simulator,name=Caliber HIG QA Compact' \
  -parallel-testing-enabled NO \
  -only-testing:'Caliber (DEV)Tests' \
  -only-testing:'Caliber (DEV)UITests/RecentDiaryUITests' \
  test CODE_SIGNING_ALLOWED=NO
python3 scripts/lint_foundation.py
```

## Verification

- The compact iPhone simulator opened yesterday's 2,100-calorie diary. A
  canceled copy left today at 1,462 calories. Confirming the copy brought
  today to 3,562 calories and yesterday remained at 2,100 calories.
- The selected date button met the 44-point minimum width and height.
  Largest accessibility text and widget routing back to today passed.
- The local calendar test crossed a 25-hour daylight-saving day and selected
  seven distinct civil dates including today.
- Foundation, Swift format, and scoped Dynamic Type lint passed.
- The signed build installed on the paired iPhone. The device was locked
  when asked to launch it remotely.
