
<!-- upc-unit-code-review dispatched 2026-11-19T02:54:06-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: upc-unit-codes    Slug: upc-unit-code-review
- Worktree: /Users/jcrock/Documents/Codex/Caliber-claude-upc-unit-code-review
- Branch: claude/upc-unit-code-review  (seed a4f1ea17672b05772b971fdd5739634e7ac4f7f3)
- Owned paths (edit nothing else):
  - (none: read-only review)
- Handoff file you must write and commit: docs/parallel/upc-unit-codes/CLAUDE_HANDOFF.md
- Mode: READ-ONLY REVIEW: do not edit or commit anything except your handoff file.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Read AGENTS.md and docs/parallel/upc-unit-codes/README.md. You are an independent read-only reviewer of the changes from parent 1c5ccc3 to the seed. Review scripts/build_packaged_database.py and its tests; Packages/CaliberFoundation/Sources/CaliberDatabase/PackagedFoodCatalog.swift and its tests; BundledBarcodeService.swift; PackagedBarcodeTests.swift; the packaged manifest; current audit evidence. Focus on exact unit alias semantics (GRM=grams, MLT=millilitres), preserving 100g/100mL basis and serving arithmetic, latest-record selection vs missing nutrition (never restore stale older rows), new release/hash pin consistency, resource bounds, unchanged manufacturer overrides, and any concrete regression. Only actionable findings with file/line and explanation; if none, say so. Do not edit app or tests, build, run tests, use simulators/devices, download files, push, access private data, activate providers, or delegate. You may read the source and evidence and inspect the actual diff. Write and commit only docs/parallel/upc-unit-codes/CLAUDE_HANDOFF.md and return the structured result. Source review only; label runtime behavior untested. A source review should not restate generic release concerns as defects. Owner's standing preference now authorizes future bounded Claude collaboration automatically; your current role remains this bounded review only.

