# Today nutrition streaks

Caliber's Today header gets a dated seven-day strip and optional streaks for consecutive
food logging and for completed days within 10% of all three saved macro goals.

| Owner | Branch | Assignment |
| --- | --- | --- |
| Codex | codex/lookbook-reference-match | Source integration, SwiftUI, verification and docs |
| Claude | claude/today-streaks-review | Read-only review of the rules and tests. Write only CLAUDE_HANDOFF.md. |

The seed contains the pure calculator and tests. Codex builds the opt-in, calendar strip and
native checks while Claude reviews the calendar calculations, boundary cases and risk gate.
