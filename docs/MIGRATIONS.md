# Migration contract v1

## Next-wave workflows

Add `DinnerSwapPlan`, `CookedRecipeBatch` and `PersonalBarcodeFood` to the live
SwiftData schema. Add an optional `DiaryEntry.cookedBatchID` so existing diary
rows reopen with their prior values and an empty batch link. New dinner and
package snapshots live in the local SwiftData store. The legacy export rehearsal
covers its supported schema. A future portable export format needs to include
the new records and their links.

## Lifter workflows

The local SwiftData store adds `SavedRestaurantOrder` and `TrainingDayPlan`.
Existing records need no initial values. The new tables are additive, without
changes to the diary, profile, saved recipe or workout entities. Saved orders
store builder IDs and selection snapshots. Day plans use separate keys for
reusable presets and local dates. No server migration or widget schema change
is needed. The typed legacy export rehearsal covers the earlier schema.

## Today streaks

The opt-in is saved locally as `today.showNutritionStreaks.v1` and defaults to
off. Counts are calculated from existing diary entries and goals. The private
store schema stays at its current version.

## October source and unit-code refresh — 2026-11-19

Replace the bundled public catalog and manifest. Public schema remains version
1; source identity/hash changes to the October release. Runtime provenance and
count bounds change together. No private SwiftData fields, saved diary values,
preferences or provider consents change. Older app readers cannot load the new
pin; install the rebuilt app and resources together.

## UPC expansion — 2026-11-19

Replace only bundled public reference data and its manifest/label supplement.
Public schema version stays 1; personal SwiftData models, saved food snapshots,
consents and providers are unchanged. A rebuilt app is required to accept the
larger resource; the older 50,000-record reader intentionally rejects it.

## Profile navigation — 2026-11-18

Presentation and navigation only. Existing UserProfile, goal setup, account
consents and widget preferences are unchanged. No migration.

## Weekly Progress charts — 2026-11-18

Read-only aggregation and presentation of existing diary and weight entries.
No stored field, preference, or schema migration.

## Macro Mix Score and widget goals

The score and projection read existing logs and goals. No SwiftData migration
is needed. The existing widget cache accepts an optional macro goals field,
and older totals-only snapshots still decode. The separate app preference
`widgets.shareMacroGoals.v1` defaults to off.

## 2026-11-01 — Diary kcal/kJ display preference

No migration or stored-data change. The existing energy preference formats
Diary, food-search and copy-preview figures. Canonical nutrition and Health
allowance values remain kcal.

## 2026-10-31 — V2 responsive presentation

No migration or stored-data change. Content/navigation/footer width bounds and
isolated UI tests only; model fields, canonical values and providers unchanged.

## Guided goal setup addition — 2026-10-28

The active SwiftData schema adds `NutritionGoalSetup` without changing existing
`UserProfile` properties or the store locator. Versioned JSON stores explicit
calculation inputs, optional target/reference weight and reviewed targets, linked
by profile UUID. A disposable disk test opens an old UserProfile-only store with
the additive entity and verifies unchanged IDs/targets before an explicit save.
No real store is deleted or replaced.

The older 15-model archive and normalized rehearsal do not yet include this new
entity. Profile daily targets remain, but guided input/target metadata would be
absent. Extend/reconcile those adapters and protected export tests before live
cutover or full export release. Neither is activated here. See
[GOAL_SETUP_VERIFICATION](GOAL_SETUP_VERIFICATION.md).

## What is delivered

Complete SQLite SQL proposals in `architecture/schema/core/001_v1.up.sql` and `stack/001_v1.up.sql`, empty-schema inverses, a deterministic schema generator, table manifest and executable Python standard-library tests. These files are not linked into the existing app and never open an app data container. Schema version1 is a fresh target-store version, not an in-place SwiftData migration number. Requires SQLite≥3.37 with JSON1; the executed host tests used SQLite3.54.0. Actual GRDB/iOS/SQLCipher combinations must be verified in Phase1.

No clinical reference records, exercise dataset, user account or sample dose regimen is seeded by SQL. P0 structures are present; the SQL does not implement Swift engines, RRULE evaluation, key management, a sync server or the complete read-model rebuild service.

## Conventions

- UUIDv7 lowercase identifiers, account-scoped composite foreign keys, UTC epoch milliseconds, IANA timezone and captured local-date buckets; entered text/unit retained beside canonical values.
- Every table has creation/update/tombstone/source metadata. Confirmed set, dose, protocol and inventory revisions are append-only. Ordinary deletion is a tombstone/revision, never a cascade.
- Identity rows start with a null head; append a revision, then point the identity to its own revision atomically. Competing revision branches stay stored. Correcting a dose's compound/occurrence requires an audited tombstone+replacement command.
- Core and Stack have separate accounts, outbox, cursors, conflicts, attachments, registries and rollups. Database tests cannot prove encryption or server authorization; those are explicit later gates.
- Fixed-point dose mass/volume uses integer µg/µL (scale0); IU/click coefficients use explicit scale6 and remain distinct dimensions. Pen calibration requires value, unit, scale and label evidence. Calculator inputs require label-confirmed final volume; added diluent is a separate optional field.
- Nutrition-day completeness is explicit; no row is not a zero day. Target constraints are defense-in-depth proposed policy fixtures, not medically approved safe intakes; automatic target creation remains disabled until input/clinical rules are reviewed.
- Local-write triggers append outbox envelopes. Remote pull must run on the serialized writer in one transaction: set that account's sync_context to remote_apply, apply already-authorized/version-checked deltas+cursor, restore mode local, then commit. Crash rolls back the flag and writes. The runtime must reject commit with remote mode still set and assert local on every new user command. Never toggle this outside the transaction.

## Copy migration from current SwiftData — Phase1, not executed

1. Inventory model version, counts, ownership and external photo files through supported SwiftData APIs. Freeze a consistent source snapshot and prepare a protected rollback copy plus manifest. No private CoreData/SwiftData SQL manipulation.
2. Allocate a separate shadow target; never point fresh SQL at the source database. Keep the old store readable. Create stable legacy_id_map entries so retrying resumes rather than duplicating records.
3. Transform FoodItem/menu/modifiers/builder groups into foods, servings, nutrients and component groups; preserve supported-double rules and user-created ownership. Copy diary totals as immutable nutrition snapshots independent of later catalog edits.
4. Copy old WeightEntry pounds using exact factor0.45359237 to kg; keep original stored value with lb label. Copy ProgressEntry date/notes/photo order and optional weight links. Use source IDs to preserve standalone weights and avoid duplicate linked entries.
5. Original entry timezone/entered units were not always stored. Do not claim they can be recovered exactly: record the migration assumption, preserve original timestamps and source values, show an import review for ambiguous day boundaries, and keep the original snapshot. No guessed historical travel timezone.
6. Copy attachment bytes to protected target staging, verify hashes and references, then atomically finalize. Test interrupted copies, missing files, low disk, locked storage and relationship failures.
7. Rebuild rollups and verify counts, totals, original values, IDs, photographs/order, relationships, expected deletion behavior, and restart after a hard kill. Compare representative days to the old app's result; unresolved differences block cutover.
8. Atomically switch the app's store locator only after verification. Retain the protected original snapshot through a defined recovery period; deletion needs a concrete retention/owner decision. A failure before cutover leaves the old app active. A failure after new writes requires reconciling those writes before restoring; do not discard new data.

## Rollback and portability

The Weekly review beta stores its day marks as local preferences. Its CSV
pilot inserts records using the existing food and diary models. The optional
cooked-batch link migration test copies a fictional pre-link SQLite fixture into
a fresh temporary directory before opening it with the current schema.

The down scripts refuse a populated store and are exclusively for disposable schema tests. Production rollback restores a verified snapshot/replays acknowledged operations; it is not DROP TABLE. Account erasure is a separate authenticated workflow that purges both local stores, keys, files, server records and retention-controlled backups; append-only audit is not an exception to an approved erasure request. No account is erased by Phase0.

Full JSON/CSV export retains schema/source/method versions and original units; attachments are a referenced protected bundle. Stack needs separate unlock and explicit inclusion. Import validates in a scratch store and shows a dry-run before a transaction touches real records.

## Phase 1 implementation status

GRDB executes bundled v1 core/Stack SQL plus `v2_foundation` and `v3_journal_indexes` on explicitly supplied fixture/demo paths. Reopen and populated v2→v3 tests pass; migration failure is transactional. The demo seed uses a checkpoint across the two stores and emits no sync outbox entries.

A public-property SwiftData adapter covers the existing 15 model types. The lossless rehearsal archive stores stable ID mappings, bytes/checksums, relationships, exact photo bytes and original entered pounds. Copy/read/reopen/retry/failure tests run on fixtures. This archive is not a normalized canonical mapping or a live cutover. The original ModelContainer/schema stays active and no private SwiftData SQLite internals are accessed. Production rollback still means restoring a verified snapshot, not dropping populated tables.

## Hosted DEV migrations

Applied `backend/supabase/migrations/001_foundation.sql` on October 10, additive `002_auth_guard.sql` and forward correction `003_auth_guard_route_cleanup.sql` on October 11, each in an explicit transaction. The additive migrations followed read-only name/prerequisite checks. Do not reapply them. The first adds the owner-bound journal/RPCs; the second adds isolated security-budget tables and a secret-guarded RPC; the third scopes retention under its existing route lock to avoid cross-route lock cycles. None converts the personal SwiftData store.

Migration 002 initializes disabled configuration. Its private setup transaction records only a generated secret digest and enables the guard; the reusable guard stays in the function-secret store. No digest/secret rotation or account erasure is automated. Tests use disposable databases and check grants, capacities/refill and failure behavior. Redeploy a reviewed compatible gateway/configuration for service recovery; dropping populated tables is not a rollback procedure. See AUTH_HARDENING_VERIFICATION.md and ADR-007.

Applied additive `004_account_lifecycle.sql` on October 12 after five read-only prerequisite checks, in an explicit transaction. It adds subject-bound account acceptance and separate recovery budget routes, retaining existing sign-in/refresh grants, counters, guard configuration and route-specific cleanup. Six hosted postflight checks pass. Do not reapply migrations 001–004 in this DEV project. No local SwiftData conversion occurred.

Hosted account self-deletion uses the supported Auth Admin API after verified bearer/password matching, not direct Auth SQL deletion. Existing foreign keys cascade that subject's journal and acceptance rows. A new disposable test account was deleted and five hosted cleanup/preservation checks passed. Local logs/photos remain intact. This hosted-only action is distinct from the future full-data erasure/export workflow and does not certify provider backup/log or Storage-object cleanup. See ADR-008 and ACCOUNT_LIFECYCLE_VERIFICATION.md.

## Local restore rehearsal — October 13

No new migration is applied. LegacyRestoreRehearsal reconstructs all 15 current SwiftData types from the version-1 saved archive into a new memory container, verifies exact recaptured rows and destroys only that memory container. The source context and archive remain unchanged. It accepts no existing context or file destination. This is a graph-compatibility check; normalized GRDB mapping, restored disk restart, protected attachments and live cutover are still required. See ADR-009 and LOCAL_RESTORE_VERIFICATION.md.

## Normalized rehearsal — October 14

`LegacyNormalizedProjection` adds a **rehearsal-only** v4 migration beneath its fixed, separately named target path. The live `FoundationStore`, shared v1–v3 schema resources, SwiftData models and app locator remain unchanged. No hosted SQL applied. Typed compatibility tables preserve arbitrary serving nutrition, quantities, original fields/photo bytes and unlinked objects that the stronger canonical gram/date schema cannot truthfully represent yet.

One immutable snapshot/timezone/reference-date boundary is supported per target; a changed snapshot needs another directory. Failure rolls back; retry/reopen preserves stable ID mappings. Reconciliation reconstructs typed fields independently of archived payload JSON and checks graph/totals/photo bytes plus the target digest. Zero migration outbox records are required. This is local copy/restart evidence only, not completed production migration, canonical repository cutover, photo vault or protected portable backup. See ADR-010.

## Food reuse and portion controls — October 14

No SwiftData model/schema, normalized rehearsal schema, live locator or hosted migration changes. A separate `food.library.favorites.v1` preference stores bounded source/content keys only. Recents and frequency are reconstructed from current logs; they are not another migrated history. Favoriting a personal food updates its existing `isSavedToLibrary` flag through the app context. Day/meal copying is an explicit user command that inserts independent snapshots, not a background migration. Existing archive versions still cover the same 15 models and do not claim to include device preference keys.

## Expanded public food catalog — October 14

No personal-data migration, live SwiftData schema change, normalized rehearsal change or hosted SQL is applied. `FoodDatabase.sqlite` is a newly bundled **public reference resource**, application_id 1128352838 and user_version 1. Its catalog_sources, catalog_foods, catalog_servings, catalog_metadata and food_search FTS5 tables are separate from private logs and canonical account tables. An app resource update supplies the new catalog; it never rewrites logged nutrition. Existing 311 Foundation IDs/values and favorite keys are preserved; SR Legacy adds its own namespace. The original FoodCatalog.json remains an unchanged reproduction/compatibility fixture and is no longer the production search backend. See ADR-013.

## Packaged barcode collection — October 15

No private SwiftData model, account database, rehearsal locator or hosted migration changes. New PackagedFoodDatabase.sqlite is a public reference resource(application_id1128352848,user_version1) with packaged_metadata/sources/products tables and canonical GTIN keys. It is separate from the generic source catalog and all personal data. Source-serving nutrition is copied into existing FoodItem/DiaryEntry fields only after Add. The optional online configuration/permission keys remain unchanged.

## Restaurant registry preparation — 2026-10-15

No private/SwiftData/hosted schema migration. RestaurantMenuCatalog.json has schemaVersion 1, a source-input SHA256 and separate public source/restaurant/item arrays. The shipped empty registry is reproducible from docs/examples/restaurant-menu-empty.json. Changing a public registry cannot rewrite diary snapshots. Runtime validation is read-only and does not insert source MenuItems. A custom item continues using the existing personal Restaurant/MenuItem models.

## Recipe metadata and normalized rehearsal v5 — 2026-10-24

`SavedMeal` adds `servings` with a default of 1 and optional, explicitly measured
`cookedYieldGrams` and `rawBatchGrams`. Existing `SavedMealItem` and `FoodItem`
relationships continue to store the ingredient snapshots. A default meal emits
the exact former version-1 archive payload; customized metadata uses a strict
version-2 payload extension with all three fields. Archive restore rejects
partial, unknown, nonpositive, nonfinite, or incorrectly typed metadata before
changing the source graph.

The separate, non-live GRDB rehearsal adds `legacy_projection_v5.sql`, a typed
metadata table and digest-version tracking. Existing completed v4 rehearsal
targets keep their v1 digest and identifiers. This is not applied to the live
SwiftData store, the Foundation locator, hosted SQL, or a user's data. See
`docs/RECIPE_VERIFICATION.md` for old-save/open, archive-roundtrip, and rehearsal
evidence. No destructive migration is performed.

## Train SwiftData entities — 2026-10-24

Four additive local entities are registered in the live SwiftData container:
`TrainingExercise`, `TrainingWorkout`, `TrainingWorkoutExercise`, and
`TrainingWorkoutSet`. They have no relationship to the existing 15 legacy model
types, so existing food, profile, diary, Progress, photo, and restaurant rows are
not rewritten. Workout-to-exercise and exercise-to-set children use cascade
deletion; an exercise referenced by history is nullified rather than cascading
through saved workouts. The bundled starter exercise rows are inserted only when
no bundled rows exist.

This is the first Train runtime slice, not the canonical GRDB cutover. The legacy
snapshot/restore rehearsal intentionally remains a compatibility proof for the
original 15 types; training data must be added to the future supported export and
copy migration before any store-locator switch. No hosted schema or Supabase
deployment changed.

## Helios app integration — 2026-10-25

No SwiftData, GRDB, hosted, or user-data migration. Existing `system`, `light`, `dark`, and `oled` preference values remain valid; only the displayed light/dark names become Frost/Graphite. Test appearance overrides run only in DEBUG when an isolated UI-testing mode is active.

`005_food_photo_budget.sql` (2026-10-27, Claude) adds the `food-photo` budget route for FUEL-10 photo estimates, keeping existing routes, counters and grants. It is **not applied** to the hosted DEV project. Apply it only when turning photo estimates on (D114); local PGlite tests cover it (`backend/tests/food_photo_test.ts`).

## Workout engine optional fields — 2026-10-27

`codex/workout-engine` adds only optional nil-default SwiftData properties to the four existing Train entities: exercise rest default, workout gym/deadline payload, row metric snapshot, and set measurement/bodyweight/effort/kind/counting/side/rest snapshots. No entities are removed or renamed. The pre-existing `isWarmup` field and weight/reps completion API remain compatible with the current screen. Every old completed set keeps its old rep-tonnage interpretation until an explicit edit; no historical body weight or duration is invented.

A disposable disk test creates the exact former four model shapes, closes their container, then opens the new schema and checks original IDs, values, relationships and volume. It never opens or migrates a personal store. Future merge/use performs SwiftData's supported additive migration; minimum-iOS runtime verification remains required. These fields do not enter the separate canonical GRDB rehearsal, hosted SQL or the 15-model legacy archive. Training export/revision storage must be completed before a store-locator cutover.

## Custom exercise shortcut and menu CSV — 2026-10-27

No additional model, private-data, hosted or catalog migration. Manual exercise creation saves the existing TrainingExercise shape. CSV preparation writes separate staging JSON accepted by the existing importer; the shipped RestaurantMenuCatalog.json remains byte-for-byte unchanged. The sample inputs are visibly fictional and are not app resources.

## 2026-10-28 — Look-book alignment

No migration. Presentation, DEBUG-only fictional screenshot fixtures and UI test
helpers change; persisted schemas, production food data and provider settings do
not. Parent workout draft caching lasts for the active screen, as before; it does
not introduce a new persistent draft format.


## Lookbook V2 design checkpoint - 2026-10-30

No migration. Additive HTML/CSS/JS design previews and documentation only, using
synthetic in-memory fixtures and no persistence/network calls. Native models,
user stores, snapshots, entitlements and hosted schemas remain unchanged.

## Native V2 Diary - 2026-10-30

No migration. DiaryNutritionMetric is a nonpersistent display value; DiaryView
reads existing UserProfile goals. No model fields, schema, user settings or
recorded food/goal/date values are rewritten. UI checks use the existing DEBUG
in-memory fixtures and the isolated Caliber Lookbook QA simulator only.


## Native V2 food and screen integration - 2026-10-30

No migration. All additions are view layout, nonpersistent presentation flags,
accessibility IDs and isolated tests. Canonical food/weight/dose data, schemas,
calculation engines, snapshots, settings and providers are unchanged. Work is in
separate QA builds with fictional in-memory fixtures; personal stores untouched.

## Diary metric swipe and widget lookbook - 2026-11-01

No migration. Meal headers and the daily nutrition summary are presentation-only;
the four summary pages read the existing DiaryEntry totals and UserProfile goals.
The HTML/PDF widget lookbook uses invented sample values and local interactions.
No WidgetKit target, App Group, entitlement, account store, user setting, or
provider configuration was added or changed. Owner data and simulator remain
untouched.

## Restaurant archive intake — 2026-11-01

No migration or app catalog update. The supplied archive remains external to the
repository; committed documents contain inventory and audit findings. No real
menu is inserted into SwiftData, normalized stores or the bundled registry.

## Packaged label supplement — 2026-11-01

No private, hosted or SQLite schema migration. PackagedFoodDatabase.sqlite and
its pinned manifest stay byte-identical. LabelFoods.json is a separate read-only
reference resource (schemaVersion 1, reviewed collection, at most 1,000 label
rows). It influences future searches/reviews; existing FoodItem/DiaryEntry copies
keep their nutrition. No settings, entitlements or providers are changed.

## Cards/widgets and Health activity adjustment (2026-11-01)

No SwiftData schema migration or existing goal/log rewrite. Add app-local
preferences widgets.shareNutrition.v1 (false), health.activeEnergy.read.v1
(false), health.activeEnergy.adjust.v1 (false), and optional explicitly confirmed
health.activeEnergy.allowance.v1. Old installations remain opted out. Health
observations are never persisted. Widget snapshots use a separate versioned JSON
cache, not a shared database. Opt-out/number-free/demo removes the exported file.
New WidgetKit target/App Group entitlement and read-only HealthKit capability
require physical-team provisioning validation before device release. No account
or team was configured, identifier registered, owner setting enabled or personal
simulator/store modified in this work.

## Progress weight preference unification (2026-11-01)

Add app-private progress.weightUnit.unified.v1. On its first unset launch,
copy a valid progressWeightUnit (pounds/kilograms) into the existing Foundation
settings massUnit and persist the marker. Preserve all other decoded settings;
invalid legacy values cannot override a valid canonical choice. Once completed,
FoundationSettings is authoritative and the legacy key is a write-only mirror.
The unit is user-changeable afterward. No data schema, stored weigh-in, photo,
calorie goal or conversion constant changes.

## Seasonal Christmas appearance (2026-11-01)

No SwiftData/SQLite, goal, log, timestamp or FoundationSettings schema migration.
New optional preference appearance.christmas.snowMotion.v1 defaults true and
controls motion only, not availability. The season is recalculated from device
local Gregorian date without a persisted unlock. Existing base theme and privacy
preferences remain intact; widgets/Health data boundaries are unchanged.

## Widget navigation verification (2026-11-01)

No database, preference, snapshot or signing migration. URL requests, navigation
paths and editor-presence holds are in-memory presentation state. A return to
today changes the selected diary date only, never a stored entry timestamp.
Debug preview construction now derives its historical day/expiry using the
existing daily snapshot constructor; the production JSON schema is unchanged.
