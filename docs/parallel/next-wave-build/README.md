# Caliber next-wave implementation

Baseline `05a62f3` on `codex/lookbook-reference-match`. Deliver Dinner Swap,
reuse of a meal from an earlier lift, measured batch inventory, and a local
personal barcode rescue.

| Owner | Branch | Assignment |
| --- | --- | --- |
| Codex | codex/lookbook-reference-match | Dinner Swap, earlier-lift meal reuse, shared model registration, integration and Xcode tests |
| Claude | claude/wave-personal-barcode | Barcode rescue, local exact-code storage, and tests |
| Claude | claude/wave-cooked-batches | Cooked recipe batch inventory, logging and tests |

Use the existing app's local SwiftData store for new entities. Codex registers
the models in the shared schema. Keep serving data and earlier diary records
exact. Simulator work belongs to Codex.
