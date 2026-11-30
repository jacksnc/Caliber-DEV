# Weekly review and beta work

Seed `38b02e8` on `codex/lookbook-reference-match`.

| Owner | Work |
| --- | --- |
| Codex | Diary day review, weekly Progress, Training entry point, CSV pilot, migration investigation and iPhone verification |
| Claude Code | Standalone Training Block Review view, dated session selection and focused tests |

Training reads `FoundationRuntime.diaryReview(on:calendar:)`, which returns
`DiaryDayReview?` (`.partial` or `.finished`) for a local date. Use an empty
diary state when there are no entries and show unreviewed for logged dates
without an explicit mark. Codex owns the shared runtime and navigation links.
All workflows use local data and require explicit review before an import write.
