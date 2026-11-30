# UPC source refresh and unit-code review — November 19, 2026

Goal: expand local barcode coverage through the October 2026 USDA release and
exact GRM→g / MLT→mL unit-code aliases, preserving completeness and privacy.

Seed: the commit containing this README (parent 1c5ccc3).

| Owner | Branch | Exclusive writes |
|---|---|---|
| Codex | codex/lookbook-reference-match | Importer, catalog, app integration, tests, global docs |
| Claude | claude/upc-unit-code-review | docs/parallel/upc-unit-codes/CLAUDE_HANDOFF.md only |

Claude performs an independent read-only source review. No app/test changes,
builds, simulators, devices, provider activation, downloads or pushes. Codex
reviews findings and integrates the handoff before closing the batch.

Sources checked by Codex:
- Official download index: https://fdc.nal.usda.gov/download-datasets/
- Linked CSV: FoodData_Central_branded_food_csv_2026-10-29.zip
- Download hash computed locally: 17f1e52ea91854d8c6c266487597bf1dd6ce63441bfe27c9e61f64e2768440c7
- GS1 T0055: https://gs1.se/en/guides/documentation/code-lists/t0055-unit-of-measure/
  GRM is gram; MLT is millilitre. Unknown GM/MG/IU/MC remain rejected.

402,991 database records; 402,992 distinct local matches after reviewed labels.
114,074 new database GTINs, 98 old GTINs absent under the new release's rules.
Without the new aliases October yields 288,534 eligible records; with them,
402,991. The database remains within 96,000,000 bytes (actual 81,235,968).
Native app units, 30 Python tests and full GTIN audit pass at the checkpoint.
Claude review and native review UI are next.
