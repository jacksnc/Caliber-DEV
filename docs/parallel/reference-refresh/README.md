# Today and food search review

Use the current committed native beta as the seed. The owner supplied visual references
with a week strip, calorie and macro bars, meal actions, compact food search, and capture shortcuts.

| Role | Branch | Ownership |
| --- | --- | --- |
| Codex | codex/lookbook-reference-match | Native changes, simulator checks, integration |
| Claude | claude/reference-refresh-review | Read-only review and CLAUDE_HANDOFF.md |

Review TodayFoundationView, FoodSearchView, and FoodEntryPass2Components for actual
navigation, meal/date retention, saved-data correctness, and accessibility defects.
Use the isolated source only. Codex owns all fixes and all simulator runs.
