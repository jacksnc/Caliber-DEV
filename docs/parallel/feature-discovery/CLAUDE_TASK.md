
<!-- feature-discovery-review dispatched 2026-11-28T21:57:54-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: feature-discovery    Slug: feature-discovery-review
- Worktree: /private/tmp/Caliber-claude-feature-discovery-review
- Branch: claude/feature-discovery-review  (seed 5e0b1f9035130d3e0b58f23801261d4a55180d80)
- Owned paths (edit nothing else):
  - (none: read-only review)
- Handoff file you must write and commit: docs/parallel/feature-discovery/CLAUDE_HANDOFF.md
- Mode: READ-ONLY REVIEW: do not edit or commit anything except your handoff file.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Read AGENTS.md, the top of docs/AI_HANDOFF.md, and docs/parallel/feature-discovery/README.md. On this specific branch, independently propose and rank three product features for lifters who already track macros. Favor original combinations of Fuel, Train, and Progress through existing native workflows. Review sources selectively (e.g. diary and saved meal timestamps/nutrition, training records/history, restaurant builder, Today cards). Identify what already exists, one real source-backed constraint per leading proposal, and what a smallest first slice could validate with beta testers. Note any reason a concept might be a weak differentiator. Do not claim competitive exclusivity or demand evidence from local source. Codex owns market research. Use fictional examples only. No network, app code, device work, or edits beyond your own handoff. Write a concise handoff, run git diff --check and the repo lint as applicable, stage just the handoff, and commit it. Once source inspection is sufficient, prioritize writing the handoff and returning a result.
