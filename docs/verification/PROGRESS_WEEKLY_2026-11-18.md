# Weekly Progress charts — verification

Branch: `codex/lookbook-reference-match`. No migration or provider change.

- PASS: three `NutritionWeekSummaryTests` covering quantity scaling, logged zero
  vs missing, average denominator, future/window exclusion, midnight/calendar
  boundaries and daylight saving time.
- PASS: `testProgressWeeklyChartsInAllThemes` on isolated iPhone 17 QA simulator,
  Graphite/Frost/OLED; per-theme visible-text clipping audits.
- PASS: `testProgressWeeklyChartsAtLargestText` on isolated compact iPhone SE QA
  simulator; Calories/Protein/Carbs/Fat headings reached, AX5 Dynamic Type and
  clipping audits.
- PASS: strict foundation lint, scoped swift-format lint, and git diff checks.
- Reviewed: exported Graphite and OLED nutrition charts, Frost overview and
  compact Frost AX5 Protein screenshot.
- Not verified: physical VoiceOver and hardware rendering on this revision.
  Personal phone/preview checkout unchanged. No TestFlight upload.

Commands: Xcode scheme `Caliber (DEV)` using isolated build copy
`/tmp/caliber-iphone-signing.zz2jKs`, existing QA simulators, and only the tests
above. Evidence: `progress-weekly.xcresult` and
`progress-weekly-compact.xcresult` in that copy. Captures exported under
`/tmp/caliber-progress-weekly-captures` and
`/tmp/caliber-progress-weekly-compact-captures`.

Remaining general beta regressions are recorded separately; these focused
passes do not certify the whole app or minimum supported iOS version.
