
<!-- wave-personal-barcode dispatched 2026-11-28T22:56:01-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: next-wave-build    Slug: wave-personal-barcode
- Worktree: /private/tmp/Caliber-claude-wave-personal-barcode
- Branch: claude/wave-personal-barcode  (seed 0853c86905d73b30e72810550ad549a25633ed2a)
- Owned paths (edit nothing else):
  - Caliber (DEV)/Models/PersonalBarcodeFood.swift
  - Caliber (DEV)/App/BarcodeLookupCoordinator.swift
  - Caliber (DEV)/Services/BarcodeNutritionProduct.swift
  - Caliber (DEV)/Views/Diary/BarcodeFoodLookupView.swift
  - Caliber (DEV)/Views/Diary/LabelScannerView.swift
  - Caliber (DEV)/Views/Diary/PersonalBarcodeFoodView.swift
  - Caliber (DEV)Tests/PersonalBarcodeFoodTests.swift
- Handoff file you must write and commit: docs/parallel/next-wave-build/CLAUDE_HANDOFF.md
- Mode: Implement the task inside your owned paths.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Build Remember This Barcode from docs/parallel/next-wave/ROADMAP.md. Use new local @Model PersonalBarcodeFood, registered by Codex in FoundationRuntime. Use the existing valid/canonical GTIN API (UPC-A and zero-padded EAN share identity; reject invalid check digits). For a code after any completed lookup (including wrong match, no match, offline, failed or permission pending), provide a way to review the user's exact package label and explicitly save the confirmed name/serving/4 nutrition values for this code without logging. Offer the normal on-device label scanner to prefill editable values and a manual fallback; do not add networks, dependencies or permission changes. Prefer a separate small PersonalBarcodeFoodView shared with the label scanner via optional callback, not edits to FoodNutritionReviewView/AddFoodView (outside scope). The lookup must check the personal record before existing OFF/USDA resolution; keep offline mode offline and label result as Your saved label. It should route to existing portion review, allow editing/replacing and removing the saved label, work on relaunch, and leave source catalogs and past diary records immutable. Ensure UI avoids saving against a code field that changed mid-flow. Unit-test canonical identity, first match, local persistence and removal, and errors as appropriate. In-memory Xcode fixtures only if worthwhile. Own listed files only, including new model/UI and tests. Codex handles schema and simulator; concise handoff. Prioritize committing reviewed changes before reaching the turn cap.


<!-- wave-cooked-batches dispatched 2026-11-28T22:56:01-05:00 -->
You are Claude Code working as a delegated subagent for Codex (the lead) on the
Caliber iOS app. Follow docs/parallel/DELEGATION.md. Nobody can answer questions mid-run.

Assignment
- Batch: next-wave-build    Slug: wave-cooked-batches
- Worktree: /private/tmp/Caliber-claude-wave-cooked-batches
- Branch: claude/wave-cooked-batches  (seed 0853c86905d73b30e72810550ad549a25633ed2a)
- Owned paths (edit nothing else):
  - Caliber (DEV)/Models/CookedRecipeBatch.swift
  - Caliber (DEV)/Models/DiaryEntry.swift
  - Caliber (DEV)/Utilities/DiaryEntryEditor.swift
  - Caliber (DEV)/Services/CookedRecipeBatchEditor.swift
  - Caliber (DEV)/Views/MyMeals/MyMealsView.swift
  - Caliber (DEV)/Views/MyMeals/CookedRecipeBatchesView.swift
  - Caliber (DEV)Tests/CookedRecipeBatchTests.swift
- Handoff file you must write and commit: docs/parallel/next-wave-build/CLAUDE_HANDOFF.md
- Mode: Implement the task inside your owned paths.
- Do NOT run xcodebuild, simulator, or scripts/test_ios.py; list them as UNTESTED.
- Never push, merge, rebase, reset, switch branches, or touch other worktrees.
- If `git commit` is refused by your sandbox, leave the changes in the worktree, say so in `questions`, and the lead will commit them on your branch.

Finish by committing your work and the handoff, then return the structured result
(status, summary, head, commits, files_changed, checks, untested, questions, handoff_path).

Task from Codex
---------------
Build Batch Counter from docs/parallel/next-wave/ROADMAP.md. Start a batch from a saved recipe in My Meals, with measured cooked yield OR explicit portion count. Treat it as one complete configured recipe and freeze full usable nutrition/source name and basis at creation, never infer mass or yield. Show remaining, eaten, shared, discarded and review the amount before logging to a chosen existing meal/date. Log one independent FoodItem snapshot (per batch basis × quantity) with a stable batch link in DiaryEntry so later quantity edits and diary deletion reconcile the right batch. Historical macro edits and saved recipe edits must leave batch basis intact. Reuse current diary mechanics (can make appropriate bounded edit to DiaryEntryEditor if it needs to preserve the link). Record shared/discarded independently from diary, allow correction, reject invalid/new over-use and show readable handling for legacy/edited excess. Preserve other unsaved app work on write failure, include one-off quantity and separate recipe batches correctly. Add local @Model CookedRecipeBatch (only one additional new SwiftData entity preferred; tell Codex if another is necessary), Codex registers it in shared schema. Keep batch state accessible from My Meals if the recipe is deleted. Unit-test exact macronutrient scaling, provenance, multiple batches, rollback, edit and delete reconciliation as appropriate. Own only listed paths; any Xcode/simulator is lead-side. Use concise implementation and commit before the turn cap.
