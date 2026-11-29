
<!-- next-wave-ideas dispatched 2026-11-28T22:51:10-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: next-wave    Slug: next-wave-ideas
- Worktree: /private/tmp/Caliber-claude-next-wave-ideas
- Branch: claude/next-wave-ideas  (seed 9b2248431e75abd790bf6f952806817cc26b6f5b)
- Owned paths (edit nothing else):
  - (none: read-only review)
- Handoff file you must write and commit: docs/parallel/next-wave/CLAUDE_HANDOFF.md
- Mode: READ-ONLY REVIEW: do not edit or commit anything except your handoff file.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Independently brainstorm and prioritize Caliber's next wave beyond the four lifter workflows in docs/parallel/lifter-workflows/SESSION.md. Start with that checkpoint and the latest AI_HANDOFF, skim relevant current sources/backlog. Recommend three differentiated, concrete user workflows for food-logging strength trainees, label existing overlap or uncertainty, and identify one buildable first slice plus a behavior-based beta test. Favor an original use of workout history, planned and actual meals, or reliable offline logging. Avoid any causal or prescriptive health inference, and any feature depending on private logs, unreviewed food sources, or new paid integrations. Codex owns market verification. Source inspection only. Deliver a concise Markdown handoff and stage and commit only that file. No app editing, other tools or device changes. Use at most four source-reading rounds before writing and committing your handoff.
