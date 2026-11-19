# ADR-014: Offline packaged-food reference collection

Accepted 2026-10-15. Scope: barcode reference lookup; no private or hosted migration.

## Decision

Bundle a separate read-only USDA Branded April 2026 SQLite catalog with 50,000 checksum-valid, US-market source products. Preserve a provider-explicit 100 g or 100 mL nutrient basis and matching label serving. Select latest publication/modification before eligibility; exclude ties, incomplete nutrition and unsupported units/preparations. Never fall back to older nutrition when the latest source record is incomplete. Document bounded editorial selection and exclusions in the manifest.

Reuse GRDB and the existing BarcodeService/review interfaces. Validate hash/schema/source/counts off the main actor once. Read local products first; an absent product may reach a configured provider only with its separate current permission and an uncanceled request generation. No camera image or personal diary is sent.

## Consequences

Local hits need no account, API key, provider contact or network permission. Initial coverage is deliberately incomplete and source labels can be old. The review shows source/release and asks the user to compare the present package. Source kcal are retained; no missing nutrient becomes zero, no density is inferred, and mL never supplies gram mass. Each saved log is an independent personal snapshot with editable values. Public source updates never recalculate existing logs.

The optional Open Food Facts adapter remains disabled pending provider/contact/terms setup. Source text fields are CC0 FoodData Central data; no package images, logos or marketing/ingredient database is redistributed. Hashes detect resource mismatch; they are not encryption or a guarantee of present label correctness.

## November 19, 2026 — Expanded eligible catalog

Increase the bounded public catalog to all 289,015 eligible records in the pinned
release (350,000-record ceiling; approximately 96 MB file bound). Keep the source
hash, schema, freshness/ambiguity policy and completeness rules unchanged. The
57.4 MB resource is loaded/validated off the UI actor. A separate reviewed label
supplement continues to override exact variants. No private-data migration or
online-provider activation. This supersedes the initial 50,000-product subset
size, not its factual eligibility or privacy rules.

## November 19, 2026 — October source and exact unit aliases

Supersedes the same-day first expansion's source pin and row ceiling: current
source is October 29, 2026, with SHA-256
17f1e52ea91854d8c6c266487597bf1dd6ce63441bfe27c9e61f64e2768440c7.
Recognize exact GRM→g and MLT→mL aliases per GS1 T0055, without density or serving
inference. Current eligible count 402,991; ceiling 500,000; file bound remains
near 96 MB. All unknown-unit, completeness and latest-version rules still apply.
Current aggregate count after reviewed exact-GTIN overrides is 402,992.
