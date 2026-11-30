# Decisions — Phase 0, 2026-10-07

## Repeat logging shortcuts

Today and Fuel offer the newest open cooked batch with a positive recorded
balance. The serving form starts with the latest meal used for that batch, or
Lunch for its first serving. The date comes from the screen that opened the
form. My Meals remains the route for selecting and managing other batches.

A product result exposes its package-label correction beside the serving
review. Camera corrections use the completed lookup's exact code and open
after the camera closes. Confirming a label changes future lookups for that
code. Confirming a serving writes the diary entry.

## Dinner Swap, cooked batches and personal barcodes

Dinner Swap pins one current-day candidate. Each option shows the effect of
one selected portion against the diary and the existing goal source. The
confirmed option is saved as an independent meal snapshot and linked to the
plan to prevent duplicate confirmation. Earlier-session food reuse uses the
existing explicit copy review.

A cooked batch stores the complete recipe values at the time it is created and
the measured cooked grams or counted portions. Diary quantities determine what
was eaten. Shared and discarded quantities have their own fields. Repeating
historical diary foods creates independent snapshots.

One personal label per canonical GTIN takes precedence locally. It uses the
person's reviewed serving and values, and its portion review identifies the
label as personal.

## Lifter workflows — 2026-11-28

- Portion impact uses the existing review's final draft totals and the same
  daily goals and energy settings as the diary. The preview never inserts food.
- A workout comparison uses the stable exercise ID, gym and weight-and-reps
  metric. It joins by local diary date and describes logged records.
- Saved restaurant orders keep option IDs and the saved option values for
  change detection. Reopening a changed menu requires confirmation.
- Day plans are an explicit reference, with reusable lifting and rest presets
  and a copy pinned to a civil date. The main goals, streaks and widget
  comparisons still use the saved Profile goals. Finishing a workout updates
  the workout status shown alongside the plan.

## Today nutrition streaks

Keep the current calendar week and the user’s week-start preference. The macro
streak uses an inclusive ±10% range per macro, starts from yesterday and compares
completed days against current saved targets. Count food logging independently.
Keep counters optional and pause them in the low-logged-energy cases described
in [the calculation notes](HOW_WE_CALCULATE.md#today-nutrition-streaks).

## Source unit codes and ongoing Claude review — 2026-11-19

Refresh packaged reference data from the official October 29, 2026 USDA release.
Accept only exact GS1 GRM→g and MLT→mL aliases alongside g/mL. Do not broaden
unknown units, fill missing macros or restore older rows when the newest is
ineligible. Keep 96 MB file bounds and raise the count ceiling to 500,000; current
eligible count is 402,991. Existing manufacturer corrections retain precedence.

The owner explicitly requested automatic continued Claude use for substantial
Caliber tasks. Record that authorization in AGENTS.md; delegate bounded work in
separate worktrees and review actual results before integration.

## Profile navigation menu — 2026-11-18

Use the owner's grouped Profile references: identity card, Account, Goals &
Tracking, widget previews and Help & Privacy. The existing profile form becomes
Personal Details. Keep every existing calculation and persistence path. Show
actual local/account state rather than inventing a name, subscription or social
handle. Widget preview tiles contain no personal numbers; opt-ins remain in
Settings. Number-free mode removes numeric-editor and history entry points.
Use existing hosted-account confirmation flows for sign-out/deletion.

## Weekly Progress cards — 2026-11-18

Use the owner's reference for capsule-bar layouts, retaining Caliber's palette
and weight trend. Put nutrition above the photo timeline. Average only logged
days, label coverage and partial today, and distinguish missing logs with a
dashed track from an explicitly logged zero. No data/provider/schema changes.

## Reference-refresh follow-up — 2026-11-18

The owner's newer Today and food-entry references supersede the November 16
week-strip exclusion. Show saved-log day indicators, meal shortcuts and macro
bars; retain the existing editable review and privacy gates. Keep the food
logging date visible below the meal selector and capture it when opening a
Today editor, independently of the dashboard's midnight refresh. Use adaptive
icon-over-title capture tiles and a 48-point meal menu target.

## Screenshot layout on the Macro Mix branch — 2026-11-16

Treat the four owner-supplied images as the visual reference. Preserve the
local branch's existing flows and calculations. Keep the Macro Mix and balance
pages available from compact nutrition cards instead of adding their height to
the default screens. Do not replace the app with Claude's divergent branch or
adopt the later custom week strip as part of this layout pass.

## Macro Mix Score and conditional projection

Use the differences between logged and saved goal energy shares for the score.
Project today's logged mix only from 25% of the combined macro energy until
that amount is reached. Compare with each goal using an inclusive 10% range.
Share only optional target grams with the medium widget, after a second opt-in.
Keep these beta defaults explicit in [How Caliber calculates](HOW_WE_CALCULATE.md).

## V219 — Evidence-led finishing polish (2026-11-04)

Apply only small presentation corrections that Codex can reproduce in the
existing Frost/AX5 demo captures: make the disabled fixed Save action readable,
keep Diary action symbols compact while their labels remain scalable, and use
opaque theme surfaces behind Settings and Progress navigation titles. Clip the
existing seasonal logo to rounded presentation corners without changing its
approved pixels. Do not infer new requirements from the models' unverified
claims, change seasonal dates, hide user data behind a new toggle, add new
widget payloads, or redesign food math/storage. Record evidence in
`parallel/final-visual-pass/SESSION.md`.

## V220 — Train cards and Profile hierarchy follow the supplied screens (2026-11-16)

Use inset rounded glass surfaces for Train's repeat/resume, Exercise Library and
History rows. Keep all existing workout actions and persisted records unchanged.
Show Profile's title in the large native navigation style while preserving Done,
account, settings and goal editing. This is presentation-only; no migration or
health calculation changes.

## V221 — Rest timing and scanner-result QA (2026-11-16)

Keep manual rest timing ephemeral: the user can start/restart an elapsed interval,
and completing a set returns the display to the existing completed-set timer.
Do not add rest records or a schema migration for this shortcut. A new set keeps
the previous set's targets. Use a fictional local barcode mock only in the
scanner-sheet UI-test route; the ordinary provider fixture continues to require
its explicit online permission.

## Beta regression and fixture CI ownership — 2026-11-02

Integrate the reviewed QA patch into the release branch while preserving the
original dirty checkout. Retain all nutrition, cancel/save, privacy and layout
assertions; source-only helper suggestions do not automatically justify further
changes after passing reproductions. Report broad and focused results separately.
Use the approved gold-on-black icon without optical repositioning; record its
source/export hashes in design/branding/app-icon.md.

CI must account for every reviewed fixture suite, not a stale nine-suite list.
Balance 24 suites across four independent hosts using prior duration evidence;
keep the slow FoodEntry audit alone. Exclude the old nonasserting Xcode template
that launches a persistent store; fail a source-coverage guard for any other
unclassified suite. A runner always creates its own simulator and cleans up only
that UUID. Existing booted devices are not test targets or cleanup candidates.
UI jobs are read-only; only the existing trusted screenshot publication job gets
repository write access. Separate shard artifacts retain all results. This is
test infrastructure, not a new app/provider/health-data capability.

## Hardware archive packaging — 2026-11-02

Prepare the first beta through a hardware Release archive on a separate branch
from committed integrated code. Do not consume another checkout's uncommitted QA
fixes or change the owner's preview. Declare the directly audited app-local
UserDefaults use (CA92.1) and local uptime interval calculations (35F9.1) in the
application manifest; a dependency manifest does not cover application code.
Keep data-collection disclosures separate from this limited API declaration.
The release archive checker reports missing icons and, by default, signing
material; compile-only runs explicitly opt out of signing checks. Presence of
signing files is not certificate/provision validation. No upload is performed.

Status: architecture proposal ready for owner review. Decisions below guide Phase 1; no application storage, UI, or deployment-target change was made in Phase 0. Details and tradeoffs live in `adr/`.

| ID | Choice | Reason / consequence |
|---|---|---|
| D01 | Retain native SwiftUI; pure Swift packages; Swift Charts. | Existing iOS preference and working app; permitted native alternative in §10.1. No React Native rewrite. ADR-001. |
| D02 | Propose iOS 17 minimum; keep the checked-in iOS 27 target until compatibility verification. | Original owner requirement. Current Xcode is 27; deployment support must be tested, not inferred. Android is a later Kotlin/Compose client, pending resolution of §12's Android Phase-1 line. |
| D03 | GRDB + SQLite target repositories; retain SwiftData until a verified copy migration. | Explicit SQL constraints, rollups and sync transactions; no access to SwiftData's private SQLite internals. ADR-002. |
| D04 | Two independent private databases; Stack keys and photos separate. | No Stack values or IDs in core caches; in-memory composition only after authorization. ADR-005. |
| D05 | Supabase auth/Postgres/storage + custom transactional outbox/cursor protocol. | Avoid premature coupling to a particular sync product; append-only revisions preserve conflicts. Cloud activation requires region/account approval. ADR-002. |
| D06 | No paid accounts, cloud deployments, external uploads, signing changes, or datasets acquired in Phase 0. | Architecture and disposable migration verification can proceed locally. |
| D07 | Versioned JSON contracts and golden vectors shared across languages. | Pure Swift on iOS; eventual Kotlin implementation must pass the same vectors. Do not add a second TS math implementation for an iOS-only client. |
| D08 | Stable calendar buckets use stored local date + IANA zone. | Later travel never moves old log dates; week start is an explicit query input. |
| D09 | Canonical kg with original decimal text/unit retained; UUIDv7 for new records. | Existing lb/UUIDv4 data is copied through a stable ID map; never reinterpret an old UUID as v7. Exact entered display is preserved. |
| D10 | Missing data is null/unlogged; measured zero is distinct. | No interpolated clinical values or trend claims; chart gaps and coverage remain visible. |
| D11 | Flags for every P1 requirement default off; P2 backlog only. | Feature maturity, privacy consent, store gate and entitlement are independent switches. P0 dependencies cannot depend on a paid P1 feature. |
| D12 | Safety/age/hide-numbers and import recovery infrastructure move into Foundation. | They must precede target editing, AI or Stack, even though full onboarding polish is in Phase 8. |
| D13 | Core live workout rest notifications/Live Activity support in Phase 2; P0 Stack notification actions in Phase 6. | Later PLAT/TRN P1 platform entries add breadth; cannot postpone the hooks required by earlier P0 acceptance. |
| D14 | Keep manual logging, basic graphs, custom foods/exercises and data portability free. | Entitlements may gate optional analytics, never access to or export of a user's records. |
| D15 | Prefer original exercise cues/illustrations; bundle no third-party data until a pinned license review. | Existing restaurant seed values also require provenance before public distribution. |
| D16 | Use 48pt interactive targets, satisfying the 44pt accessibility minimum. | One-hand logging and largest Dynamic Type; numbers never shrink to illegibility. |
| D17 | Dose/volume fixed point; entered IU, pen clicks and syringe graduations remain different dimensions. | No generic IU↔mg conversion or inferred dose. ADR-005. |
| D18 | Calculator release blocked pending qualified policy/legal review; reverse dilution suggestions off. | §11 prevails over STK-06 ambiguity. A disclaimer alone does not establish store eligibility. |
| D19 | Photo vault and Stack private lock protections precede sensitive capture, even where tagged P1. | Security controls are prerequisites, not paid upgrades. |
| D20 | No live-store migration in this delivery; SQL down scripts are disposable-test tools. | Real rollback is verified snapshot restoration; never drop production tables to roll back. |
| D21 | Domain accents stable, neutral outcomes, safety-only red; externalize strings in Phase 1. | Semantic JSON tokens are delivered now; no visual overhaul of current screens in Phase 0. |
| D22 | Current Git branch `codex/phase0-architecture`; phase-only commit; no push. | Existing staged/uncommitted source is preserved; local repo has no configured remote. |
| D23 | Diary, search and copy previews use the saved kcal/kJ display preference; storage, totals, editors, label facts and Health allowance remain kcal. | Convert only after calculations; do not write rounded display values back. Keep source nutrition facts in the units supplied by the label. |

## Explicit approval points
1. §10.1 allows native iOS and PLAT-10 defers Android, while §12 Phase 1 demands both simulators. Recommended amendment: Phase 1 verifies iOS; Android remains the later Kotlin client. Owner approval required under §0.4(d).
2. STK-06 release eligibility needs a human policy/legal determination; recommended proceed with logging and isolated calculator research, keep its release flag off until qualified. No store submission is authorized by Phase 0.
3. Paid providers/hosting region, dataset terms and any irreversible conversion will be brought back when concrete and necessary. They do not block this architecture package.

## Calculation defaults to freeze before engine implementation

These are engineering conventions for deterministic tests, not clinical clearance. HOW_WE_CALCULATE lists the ambiguities; this table resolves routine conventions while keeping genuine source/clinical gates open.

| Issue | Proposed deterministic default |
|---|---|
| M01 | Finite nonnegative load and positive integer reps; RPE 0–10, nonnegative RIR. Reject a formula-specific denominator/domain failure (Brzycki requires reps <37), without rejecting the underlying high-rep log. Use §9 formulas even at one repetition and label estimates. Low-confidence/PR exclusion if observed **or effective** reps exceed 12. Original Mayhew/Wathan/Lander forms need source verification before coding. |
| M02 | Reject assistance greater than captured bodyweight rather than create negative load. Store bodyweight/source snapshot at completion. Historical snapshots change only through an explicit edit/recompute command. Count-both multiplies per-hand tonnage only, not set count. Warm-ups never earn PRs. |
| M03 | Last valid reading per stored local day, stable `(occurred_at, id)` tie break; recompute that day and all later EWMA values after edit/delete. n is elapsed civil days between these buckets, never elapsed 24-hour intervals. Raw readings remain visible. |
| M04 | Explicit user day-complete status is required for intake coverage; unknown days are not zero. Prefer a 21-day window, allow 14–20 complete elapsed-day span with ≥70% days complete and ≥7 dated weigh-ins spanning the interval. Use endpoint trend difference over elapsed days and mean recorded complete-day intake; missingness is a displayed limitation. Weekly clamp applies once per week from the last accepted target. Confidence starts as qualitative coverage/stability, never an invented statistical CI. |
| M05 | A user selects the published formula coefficient explicitly; unknown eligibility disables automatic target calculation and offers manual tracking. Propose the larger of 0.6g/kg and 20% energy for fat minimum; if protein+fat leaves negative carbs, return incompatible targets rather than negative grams. Clinical applicability/override policy remains open. |
| M06 | Relative mismatch = abs(label kcal − computed kcal) / max(label kcal, computed kcal); both zero means no mismatch; flag strictly >10%. Preserve label calories, explain fiber/polyol/rounding limitations. Never double-count alcohol calories if already included in the label total. |
| M07 | Fixed-point scale and capacity come from explicit dimensioned device/label data. Retain full intermediate decimal precision, round labels only, show unrounded versus drawable values and never silently modify target amount. Reject overflow/unrepresentable values. Final-versus-added-volume handling and instrument eligibility await qualified review. |
| M08 | No IU↔mass or pen-click conversion without authoritative product-specific factors. Incompatible blend dimensions fail. PRN/unknown future schedule yields unknown days of supply. No source-derived clinical recommendation is inferred. |
| M09 | Elapsed time before the event contributes zero. Positive half-life and nonnegative elapsed time; use analytic equal-rate limit when relative rate difference ≤1e−6, with continuity tests. Unknown half-life disables the model. Absorption parameter sources remain a review gate. |
| M10 | Average ranks for ties; undefined correlation for constant series. Positive lag pairs X(day) with Y(day+lag), only actual paired days; require ≥14 pairs and ≥14-day span. Use deterministic seeded moving-block bootstrap (2,000 resamples; block length max(2, round(n^(1/3)))) with percentile CI; report autocorrelation/coverage limitations and multiple-search warnings. Statistical review precedes released insights. |
| M11 | Aggregate same-day values first, Theil–Sen over distinct day pairs, unscaled median absolute residual deviation. Require ≥14 readings over ≥14 days and absolute predicted change over that window >2×MAD plus a unit-specific minimum meaningful change; flat/zero-slope stays 'No clear trend'. Version minimum-change constants after review. |
| M12 | Official coefficients and category definitions remain unimplemented until a pinned, dated source plus worked examples is approved. No fabricated strength percentiles or medication reference values. |

The target schema must retain an explicit complete-day nutrition status for M04; presence of a food row alone cannot establish a fully logged day. Confidence and statistical defaults are inspectable, versioned assumptions, not efficacy claims.

## Phase 1 implementation decisions — 2026-10-08

The owner's “Go” accepted ADR-001's native iOS / later Android amendment. Phase 1 implementation proceeds under that approval; hosted services remain unconfigured.

| ID | Choice | Reason / consequence |
|---|---|---|
| D23 | Six targets/products in one local Swift package. | Independent boundaries without six separate resolver manifests; ADR-006. |
| D24 | iOS deployment target 17; Xcode project format 77. | Compile-time availability verified with current SDK; actual iOS17 execution remains a gate. |
| D25 | Keep live SwiftData; test lossless copy archive on fixtures only. | Avoid unapproved irreversible conversion; canonical mapping/cutover remains future work. |
| D26 | Separate deterministic fictional store, fixed 12-month endpoint and resumable seed checkpoint. | Demo cannot mix with personal diary; retry produces identical records. |
| D27 | Journal-first local/server sync, immutable branches and causal resolution. | Historical resolutions preserve unknown newer branches; domain adapters are not implicitly implemented. |
| D28 | No hosted activation until provider/region/account configuration. | Required setup question remains pending; no cloud account, key or upload was created. |
| D29 | Ephemeral HTTP session, no redirects/cookies/cache; Keychain credentials; typed safe diagnostic vocabulary. | Reduce credential persistence and prevent arbitrary health text in new diagnostics. |
| D30 | Calendar-based chart windows and distinct-day coverage, no interpolation across missing days. | Sparse records cannot stretch “1W” to several months. |
| D31 | English string catalogs with explicit regional formatting choices. | No false translation claim; complete localization audit remains required. |
| D32 | Checkpoint the exact existing app before the Foundation commit. | Hash-verified baseline preserves owner work and makes the Foundation diff reproducible. |
| D33 | CI runs fixture-only UI suites; existing restaurant UI scripts excluded until isolated. | Those older scripts can use the personal persistent store. Unit tests still exercise restaurant editing. |
| D34 | Minimum-OS, hosted CI/cloud, chart image baselines and device budgets stay open. | Local test success cannot establish production or physical-device acceptance. |


## Foundation follow-through — 2026-10-08

| ID | Decision | Reason/evidence |
|---|---|---|
| D35 | Use the owner's existing Caliber DEV Supabase project, `tuvbdozxtkcxnojxbvlh`, `us-east-1`. | Owner selected existing Supabase and supplied its dashboard link; authenticated overview verifies URL/region. No account or key was created. Supersedes D28's unanswered provider choice; hosted deployment remains pending. |
| D36 | Public metadata only in the app; project-scoped Keychain; separate deployment activation flag. | An unverified endpoint cannot silently become active. No client API key/service-role credential. Region routing is requested, not represented as verified full data residency. |
| D37 | Clear local session first; attempt current-session server logout afterward. | Offline logout stays possible. Report remote uncertainty; concurrent newer login remains intact. Supabase verifies authentication and fixed local logout scope. |
| D38 | Locale-aware strict decimal parsing across legacy and Foundation forms. | Preferences must apply to entered values and fractional edits without silent rounding/grouping reinterpretation. Tests cover both decimal separators and finite boundary values. |
| D39 | Verify largest-text chart routes and accessibility audits on the available simulator; keep minimum-OS gate open. | iOS 17.5 arm64 download was unavailable through installed Xcode. Compiling for deployment target 17 with SDK 27 is not runtime proof. |

## Local readiness fixes — 2026-10-10

| ID | Decision | Reason/evidence |
|---|---|---|
| D40 | Use a persistent full-width bottom control to exit the fictional demo. | The native navigation toolbar constrained its text at Accessibility XXXL. A wrapping body label and minimum 48pt touch area stay reachable across chart routes. |
| D41 | Put the Sendable account transport protocol in CaliberIntegrations; keep the UI model on the main actor. | An app-local protocol inherited the app target's main-actor default and prevented independent actor transports. Failed restoration remains retryable without restarting. |

## Hosted preparation — 2026-10-10

| ID | Decision | Reason/evidence |
|---|---|---|
| D42 | Stage the exact tested bundle and atomic migration in the existing DEV project; compare editor copies before deployment. | No applicable Supabase connector or installed CLI was available. Fresh metadata confirms object names are available. Browser permission/authentication changes need action-time confirmation; app activation remains off until hosted verification. |
| D43 | Verify deployed catalog permissions separately from positive authentication. | The catalog query catches RLS and public-execution regressions locally. Hosted simulated-claim fixtures cannot prove JWT/sign-in/refresh/logout behavior. No personal records or credentials are needed for preflight. |

## Hosted deployment — 2026-10-10

| ID | Decision | Reason/evidence |
|---|---|---|
| D44 | Apply only the approved Foundation migration and gateway relay setting to DEV; keep app activation off. | Owner gave action-time approval. Six hosted permission checks, twelve simulated-claim behavior assertions, eleven HTTP rejection requests and eighteen genuine signed-token criteria pass. Provider hardening remains required. Other existing auth settings were inspected, not changed. |
| D45 | Create only the two named fictional confirmed DEV users under the owner's explicit “you do it” authorization. | This instruction supersedes the initial browser-guideline handoff. Independent generated passwords were held in a private temporary file, never printed or committed, and discarded after verification. The interactive runner keeps response tokens out of reports. Both test accounts and their synthetic notes remain; all test sessions were logged out. |
| D46 | Treat the current Auth limits as provider controls, not verified per-device gateway protection. | IP forwarding is off and the anonymous server key cannot use forwarded-IP rate limiting. Shared egress and existing signup/CAPTCHA settings require a reviewed hardening design before activation; no key/limit/protection was changed as a shortcut. |

## DEV authentication safeguards — 2026-10-11

| ID | Decision | Reason/evidence |
|---|---|---|
| D47 | Disable public signup in the existing DEV project; retain existing-user email access and confirmation. | Implements the brief's disabled-by-default registration policy under the owner's request for the next safeguards. Saved/reloaded provider state proves signup off; anonymous signup stays off. No invitation/email, real-account edit or data deletion. |
| D48 | Use guarded, shared Postgres token buckets rather than a process-local or caller-IP counter. | ADR-007; uses existing stack and database, no service-role key/new provider. A generated internal server-only guard authenticates the constrained budget RPC; private tables store only its digest and keyed identifiers. Six simultaneous hosted attempts cannot overspend a five-token identity burst. |
| D49 | Use separate sign-in/refresh capacities and leave local-scope logout outside these budgets. | A depleted login bucket cannot obstruct logout. Guard outages deny pre-login calls; 429 surfaces a localized wait message. Existing provider limits remain unchanged; global availability/direct-Auth/retention limitations stay explicit. |
| D50 | Use a separate fictional `auth-guard` fixture pair and owner IDs for the deployment regression. | Preserve the earlier QA fixture ownership/history. Eighteen genuine auth criteria pass; all issued sessions logged out and temporary credentials removed. Two new ordinary accounts/synthetic notes remain, without emails or personal health uploads. |
| D51 | Scope expired-counter cleanup to the already-locked route; preserve migration 002 and apply forward correction 003. | Final review identified a possible cross-route lock cycle after idle periods. Fresh database tests verify isolation of cleanup; existing grants/configuration and Auth/owner/limit contracts remain intact. Hosted source/body checks verify the final definition. |

## Optional account lifecycle — 2026-10-12

| ID | Decision | Reason/evidence |
|---|---|---|
| D52 | Require versioned optional account permission before restoration, login and recovery. | Email/auth/security processing is disclosed separately from health sync, photos, AI and analytics. Server acceptance is tied to the authenticated subject and server clock; local withdrawal preserves logs. ADR-008. |
| D53 | Use email recovery codes with no returned/saved recovery session. | No custom URL/deep-link setup; independent guarded request/verify budgets and explicit revocation uncertainty. The existing dashboard requires SMTP before template editing, so sender setup and actual delivery remain pending. No provider credentials or paid account were supplied. |
| D54 | Limit server administrative use to password-reauthenticated self-deletion. | Built-in service-role environment key only; never exposed to client/artifacts. Authoritative Auth subject must match password authentication; no caller-selected target. This narrow capability supersedes ADR-007's earlier no-admin-route statement. |
| D55 | Preserve local health data when deleting only the hosted account. | UI explicitly explains scope; credential clearing occurs after server acknowledgement, with recoverable Keychain failures. Dedicated simulator proves a local progress note survives. |
| D56 | Apply additive migration 004 without resetting counters, and delete only a new disposable lifecycle fixture. | Hosted twelve-criterion probe and catalog cleanup pass; four earlier QA accounts remain. No personal migration/upload/deletion occurred. |
| D57 | Leave app activation off until sender and provider safeguards are verified. | Local/hosted permission and deletion proof do not certify email delivery, provider retention, public bot protection, encrypted domain sync or full Phase 1. |

## Local restore rehearsal — 2026-10-13

| ID | Decision | Reason/evidence |
|---|---|---|
| D58 | Defer email setup and continue local Foundation work. | Owner explicitly selected this option; no sender/provider/hosted configuration is changed. |
| D59 | Restore saved legacy snapshots into a fresh in-memory SwiftData graph. | ADR-009: all 15 types can be checked without a live store/file destination. A disk-copy experiment exposed retained-handle cleanup diagnostics; the planned canonical target remains GRDB. This is mapping evidence, not disk durability. |
| D60 | Fail on unknown fields, inconsistent references/types or changed totals rather than silently repair a copy. | Exact recapture includes photo bytes, UUIDs, inverse relationships, menu/diary nutrition and original pounds. The future normalized projection must independently reconcile this evidence. |

## Food pipeline and normalized copy — 2026-10-14

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D61 | Keep normalized conversion in a separately named `normalized-rehearsal-v1/normalized-copy.sqlite` target. | One immutable archive snapshot per target, stable UUIDv7 mapping, strict reconciliation and atomic retry; no live locator switch. ADR-010. |
| D62 | Preserve legacy portion nutrition in typed compatibility tables when gram mass is unknown. | Canonical per-100g nutrition and food-log gram columns cannot truthfully represent an old arbitrary serving. No invented 100g basis, density, target date or historical timezone. Canonical metadata/meal/weight/note projections coexist with exact typed legacy values. |
| D63 | Bundle 311 complete USDA Foundation foods from the pinned April 30, 2026 CC0 archive. | Offline search has a reproducible source and preparation qualifiers; null, missing and negative source nutrient values are omitted, never converted to zero. ADR-011. |
| D64 | Review an immutable source, then save a new editable personal food and diary snapshot. | Grams scale the explicit basis once; optional macro edits apply to that portion. Existing SwiftData schema stays unchanged; source ID/basis remain in the existing serving description. Structured live provenance migration is later work. |
| D65 | Build a native on-device barcode scanner and keep manual entry available. | GTIN text/checksum validation preserves zeroes and UPC/EAN equivalence. No camera image is uploaded; UPC-E is explicitly unsupported. Physical-camera validation remains required. |
| D66 | Keep online lookup `provider: pending`; implement an optional Open Food Facts v3.6 adapter against fictional fixtures. | Provider choice and reuse terms, real owner contact and current usage setup are unresolved. No product lookup/ingestion or setup-form submission occurred. Adapter defaults to staging when explicitly configured. |
| D67 | Require separate versioned permission before online barcode transmission. | Account consent is unrelated. Fixed host/fields, bounded ephemeral transport, cancellation/stale-result guards and manual fallback keep the request limited to the barcode and connection metadata. No photo, diary or account token is sent. |
| D68 | Reject barcode nutrients without complete kcal/protein/total-carbohydrate/fat and one explicit basis. | Current OFF carbohydrate fields distinguish net from total. Do not infer missing zeros or volume density; keep community data visibly reviewable and separate from USDA. |
| D69 | Extend restaurant search and personal restaurant creation; defer new official menu imports pending reuse rights. | Public source links help label checking. Existing menus remain visibly sample data; custom item editing/deletion and eligible Chipotle doubling stay intact. No logos/media or new official nutrition tables copied. |
| D70 | Run food/restaurant UI tests with the existing isolated-memory test launch flag. | UI gestures must not populate a person's real diary. Disk persistence is tested separately through storage fixtures. Email setup remains pending at the owner's request. |

## Food reuse and portions — 2026-10-14

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D71 | Derive recent/frequent foods from existing logs and keep favorites as versioned local keys. | No new persistent model or duplicate history table. Future days are excluded; the newest logged quantity becomes the reuse default. Favorite settings store FDC identifiers or content hashes, not nutrition, notes or photos. |
| D72 | Group personal foods by exact name, serving, source, numeric values and menu identity, not copied FoodItem UUIDs. | Independent log copies can still appear as one food in history. Different preparations, portions and personal edits remain separate. Length-framed SHA256 is an identity key, not encryption or a claim of anonymous data. |
| D73 | Favoriting a personal food also saves it to My Foods; removing a star keeps its saved copy. | Favorites survive removal of the originating log without deleting diary data. A failed save restores only this food's flag. The 500-key bound refuses additions visibly rather than dropping existing favorites. |
| D74 | Support grams, weight ounces and source-defined portions only where their basis is known. | 1 oz = 28.349523125 g. Preserve exact selected grams and macro edits when only the display unit changes. Editing the numeric amount resets an override. Unknown mass supports the stated portion multiplier only; no guessed cup/tablespoon/density conversion. |
| D75 | Review selectable foods before copying a day/meal, defaulting to the previous local calendar day. | Use Calendar day arithmetic across DST. Preserve baseline nutrition, quantity, note and provenance in independent new FoodItems/DiaryEntries; completed same-day previews retain the original source IDs. Validate all selected rows before any insertion; failed save removes only attempted copies. |
| D76 | Carry the selected diary meal and date through search, barcode, saved meals and restaurant reviews. | A breakfast/past-day Add route must not silently default back to today's Snack. Existing stand-alone review initializers retain usable defaults and editable pickers. |
| D77 | Keep all live SwiftData models/schema and hosted settings intact. | Favorites add one separate preference key. Touched legacy screens receive strict formatting and equivalent for-in loops, not a replacement persistence design. History is derived once per search render; visible shortcut lists are bounded. Full large-history/device performance remains a separate verification gate. |
| D78 | Gate fictional UI seeds on DEBUG + an isolated-memory test launch. | Three fictional diary rows exercise recents/copies without populating personal storage. Add a pre-cancellation check before any barcode provider call; provider/menu/email setup decisions remain pending. |

## Expanded source database — 2026-10-14

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D79 | Ship a separate read-only SQLite food catalog using the existing GRDB package. | Public source tables and FTS search can grow without inserting source rows into a person's SwiftData store or switching the normalized rehearsal locator. ADR-013. |
| D80 | Combine pinned Foundation April 2026 and SR Legacy April 2018 releases; keep their distinct FDC identities and preparation names. | 8,104 complete foods replace 311-food production coverage. SR is historical and not current restaurant coverage. Foundation wins equivalent-relevance search ties; different foods are never merged merely because names resemble each other. |
| D81 | Import household measures only when USDA supplies a positive amount and measured gramWeight. | gramWeight already describes the whole displayed source amount. A listed 2 tbsp serving of 32 g weighs 32 g, not 64 g. No guessed density, household conversion or cooked yield. |
| D82 | Pin input ZIPs and verify a manifest-bound database hash, source/schema/row/index integrity and counts. | Bounded importer rejects missing nutrition and ambiguous portions; both outputs are staged and handled failures restore the previous pair. A process interruption between replacements fails closed on the next hash check. Byte reproduction uses the manifest's SQLite writer version. |
| D83 | Validate the source database off the main actor once; share the resulting read-only connection across food screens. | Full Debug validation takes hundreds of milliseconds; small indexed queries remain synchronous and bounded to 200 results. Loading UI keeps manual entry available. This is not physical-device first-paint certification. |
| D84 | Extend the existing favorites key allowlist with usda-sr-legacy IDs. | Existing Foundation/personal preferences remain intact. Entered source measure and resolved grams are retained in the existing personal serving description, without a model migration. Full structured personal provenance and preference portability remain open. |

## Offline packaged-food coverage — 2026-10-15

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D85 | Ship a bounded, separate USDA Branded offline barcode collection before activating a remote provider. | 50,000 real reference products require no API key or barcode transmission. This is a documented initial US-market subset, not all products/current-label verification. ADR-014. |
| D86 | Preserve explicit per 100 g vs per 100 mL basis and matching label serving. | USDA's current Branded documentation distinguishes the two; volume never implies gram mass. Unknown units/preparation, missing macros and ambiguous versions are excluded instead of guessed. |
| D87 | Select newest publication then modification per GTIN before eligibility/completeness. | Tied newest versions are excluded; an incomplete latest record never falls back silently to older nutrition. The manifest records editorial brand priority and subset exclusions. |
| D88 | Check local data first and require separate permission before any online fallback. | Local hits work with permission off; cancellation/generation checks before a local miss can reach a provider prevent stale codes leaking online. Existing OFF setup/terms remain pending. |
| D89 | Keep packaged sources independent of generic source tables and private snapshots. | Read-only pin/schema/integrity/GTIN checks, off-main shared loading and independent editable logs preserve existing data. No private schema or hosted migration. |

## Restaurant import preparation — 2026-10-15

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D90 | Prepare a deterministic permission-gated registry, shipping it empty. | Owner authorized steps 1→2→3; no licensed restaurant source was supplied. ADR-015 avoids inventing current menu coverage or reuse rights. |
| D91 | Read imported menu rows as immutable values; save only reviewed personal food snapshots. | Avoid importing a source graph into private SwiftData through a MenuItem relationship. Source ID/date stay in serving text; personal restaurant additions remain editable. |
| D92 | Keep FUEL-13 off and fictional previews restricted to DEBUG + isolated-memory tests. | Dataset permission declarations are not proof of a rights review. Production rejects fictional registry output, invalid nutrition, ambiguous IDs and unsupported serving bases. |

## Reusable recipes and meals — 2026-10-24

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D93 | Keep the recipe editor draft-only until Save and snapshot each ingredient into the existing `SavedMeal` / `SavedMealItem` / `FoodItem` graph. | Cancel writes nothing; later source edits do not rewrite a recipe. This reuses the existing local model instead of adding a second recipe table or importing read-only catalog rows into private storage. |
| D94 | Store batch servings and only explicitly measured cooked/raw batch gram values; compute cooked ÷ raw only when both are present. | Weight determines portion allocation and a descriptive yield ratio only. It never changes nutrients or implies cooking retention, density, or a guessed raw/cooked conversion. |
| D95 | Log ordinary recipe portions as independent ingredient diary snapshots; a reviewed macro override logs one personal combined entry. | Saved recipes and previous diary entries remain unchanged when a recipe is edited or deleted. A single context save covers each diary portion; failed saves remove only the attempted rows. |
| D96 | Preserve the exact legacy version-1 saved-meal payload for all default metadata and use a strict version-2 extension only for customized recipe metadata. | Existing archives stay byte-stable. The normalized rehearsal advances additively while completed v4 target digests and source IDs remain unchanged. |

## Train and profile foundation — 2026-10-24

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D97 | Make Train a primary tab, put Profile in the former Settings position, and keep Food Library reachable from Diary. | The five-tab limit keeps Today, Diary, Train, Progress, and Profile one tap away. Settings and account controls remain under Profile; existing food-library UI tests follow the new route. |
| D98 | Add the first Train records as additive SwiftData entities while the verified GRDB cutover remains pending. | An empty workout, exercise choice, set completion, resume, finish, and history work in the current app without touching the separate normalized rehearsal or hosted service. Each confirmed set explicitly saves its canonical kilograms and entered unit. |
| D99 | Ship only a small original starter exercise list in this slice. | The required 600+ catalog stays incomplete until a specific dataset and media license are pinned and reviewed. Custom exercises work offline; the starter list makes the logger demoable without copying proprietary cues or media. |
| D100 | Expose the Mifflin–St Jeor starting estimate only after explicit coefficient selection and enforce product safety rails in the pure engine and manual goal editor. | The app does not infer the coefficient from identity or appearance. Cut goals are blocked below BMI 18.5, weekly loss above 1% is rejected, and 1,200/1,500 kcal floors are applied. Results remain editable estimates stored locally; clinician override and full onboarding eligibility remain open. |

## Helios app integration — 2026-10-25

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| D101 | Import the owner's HeliosDesign package, token source, look book, and validators from Claude commit `d017a1aaecbad29372bb93ead3ac98cabec153fa`. | This selectively integrates the design work without merging unrelated math engines or replacing working app services. `design/tokens.json` is the runtime color source; the earlier architecture palette remains a historical proposal. |
| D102 | Keep the current five native tabs and native lists/forms; use Helios canvas, opaque list surfaces, glass dashboard cards, semantic colors, and the existing theme preference values. | Retains swipe/edit/accessibility behavior and local settings compatibility. Light is labeled Frost and dark Graphite. OLED retains a black canvas. List rows deliberately use the opaque fallback to avoid repeated blur/shadows while scrolling. |
| D103 | Test themes through isolated DEBUG launch options and in-memory health stores; record screenshot/audit evidence. | Personal logs, account credentials, and camera images are not used for UI verification. Native camera controls retain their preview behavior. No schema, API, hosted setting, or food-data source changes. |
| D104 | Separate default-size clipping checks from the AX5 system audit and measure actual text growth with fresh app launches. | Xcode 27's default-size Dynamic Type run reports several lazy-list nodes as unsupported or unresolvable during resizing. Preserve that failed result as an open verification item; do not suppress individual issues or claim the original audit passes. The growth check provides independent layout evidence. |
| D105 | Keep Python verification import-safe and exclude generated dependency directories from local documentation checks. | Unittest discovery must not launch Xcode; `.build` checkouts are third-party content outside Caliber's Markdown contract. Real repository documentation still receives link checks. |
| D106 | Keep project serialization at Xcode 16 format (77), matching its existing preferred format and the pinned Xcode 16.4 CI toolchain. | The initial GitHub run rejected Xcode 27's format 110 before compiling. Existing object types are supported by format 77; only the serialization version changes. Verify on both local Xcode 27 and CI instead of silently requiring a newer runner. |
| D107 | Spell out the headers of the three nested menu/workout sections with `Section { ... } header: { Text(...) }`. | Xcode 16.4 selected an unavailable ChartContentBuilder overload for the dynamic-title convenience form. Explicit SwiftUI headers preserve the rendered labels and data while removing the ambiguous overload. |
| D108 | Build `RestaurantDetailView`'s list from five `@ViewBuilder` properties inside the existing `Group`. | D107 was not enough: the third CI run still failed at the inner `ForEach`. One builder holding the whole list was beyond what Xcode 16.4 type-checks, so it fell back to a Charts overload. Splitting it keeps one `.listRowBackground` and the same rows. The fifth run then failed the same way in `ImportedRestaurantMenuView`, and CI stops at the first failing file, so every list that loops over sections with their own loops (Diary, Build Your Own, imported menus, active workout, workout summary) now builds each section in a `@ViewBuilder` function. Run 6 showed that was still not enough for the two restaurant screens, so their rows are now separate views (`RestaurantMenuItemRow`, `ImportedMenuItemRow`), which Xcode type-checks on their own and reports real errors for. |
| D109 | Reverses D101's exclusion of the math engines: import `HeliosTime`, `TrainingCore`, `NutritionCore`, `StackCore`, `InsightsCore`, `FoodCore` and `RestaurantCore` from Claude commit `d017a1aaecbad29372bb93ead3ac98cabec153fa` as sibling local packages, tested in CI and not linked into the app yet. | The owner asked for them on 2026-10-26. They stay separate Swift 5.9 packages (like `HeliosDesign`) rather than new `CaliberFoundation` targets, so their 402 tests run unchanged without a Swift 6 migration. Before any screen uses one, check it against `HOW_WE_CALCULATE.md` and AGENTS.md. In particular, `RestaurantCore`'s `DishEstimator` estimates unlisted restaurant nutrition, which AGENTS.md forbids, so it must stay unused. |
| D110 | Adopt the brief's navigation (§1.2) as drawn in the look book: Today · Train · Fuel · Stack · Progress in a floating glass bar with a detached Quick Log button; Profile and Settings open from an avatar on each primary screen. Diary becomes the Fuel tab. Stack is listed only after the owner opts in. | The owner asked on 2026-10-26 for the app to match the look book closely. `TabView` stays underneath with its bar hidden, so each tab keeps its navigation state. Five labels cannot grow inside one bar, so at accessibility text sizes the bar shows icons with the large content viewer, as the system bar does. UI tests reach tabs by `tab-<name>` identifiers. |
| D111 | Build a first Stack slice at the owner's request (2026-10-26): user-entered compounds with their own amount, schedule and optional supply; today's doses with log and skip; a double-dose check; the illustrative estimate behind `feature.stk-10` (default off); opt-in under Settings → Modules; a separate SwiftData store excluded from backup with complete file protection (D04); a Face ID/passcode lock and app-switcher cover (D19); and a `CALIBER_OMIT_STACK` build flag. Scheduling, dose states, the double-dose guard and the estimate come from `StackCore`, now linked with `HeliosTime`. | Logging only (§5.1, §11.3). No field is prefilled with a suggested amount, time or half-life; the estimate needs a half-life and its stated source, follows HOW_WE_CALCULATE's instant-absorption formula and is labelled as not a blood level. `StackCore.ReconstitutionCalculator` (STK-06) stays unused pending the D18 review. Not yet built: reminders (STK-05), injection-site map (STK-08), side effects (STK-09), reference list, version history, the region kill-switch source and an encrypted store. With no device passcode the lock cannot work, so Stack opens and says so. None of this clears the COMPLIANCE release checklist. |
| D112 | Run UI tests and accessibility audits on the newest Xcode installed on GitHub's macOS 26 runners (Xcode 26.6 on the image as of 2026-10-27; a newer one is picked up automatically); keep the Xcode 16.4 job for lint, packages, an app build and unit tests. The deployment target stays iOS 17. | On iOS 18.5 the system audit kept flagging text as clipped or partly scalable with no element attached, after the identifiable causes (tab labels, Today's ring) were fixed; Astra's same suites pass on Xcode 27. The owner allowed dropping iOS 18 testing on 2026-10-26. iOS 17–18 builds are still compiled in CI; behaviour on an iOS 17/18 device is not covered by UI tests and needs a manual check. |
| D113 | UI tests run each accessibility audit twice and fail the issues reported on both passes; every issue from both passes is printed with its element (`auditRepeatedIssues`). | On macOS 26 / iOS 26.5, runs 23-30 (2026-10-27) showed the AX5 "Dynamic Type partially unsupported" check flagging different unchanged screens on different runs (the scanner, Exit Demo, and once Stack) and passing them on others with no code change. A real problem repeats on the second pass; this keeps the audit useful without suppressing any issue type. Revisit if a newer Xcode stops the flicker. |
| D114 | Build FUEL-10 photo estimates at the owner's request (2026-10-27), off by default (`feature.fuel-10`, which is also the person's consent) and inert until the owner sets `ANTHROPIC_API_KEY`, `CALIBER_FOOD_PHOTO_ENABLED=true` and the auth guard, and applies migration 005. The gateway route `ai/food-photo` checks the session with Supabase Auth, spends a per-account budget (3 per 5 minutes, 30 globally), and asks `claude-opus-5-5` for food names, grams and confidence only, with a JSON schema that has no nutrient fields and the server-side refusal fallback. The app downscales and re-encodes the photo (no EXIF), maps each item to a USDA food, and opens the normal review with the grams filled in. | AGENTS.md says not to estimate missing food mass; the owner explicitly asked for a photo estimator, and the brief (FUEL-10, AI-07, §11 AI safety) defines this flow: the model proposes items and grams, macros come from the database, and the user confirms. Grams are labelled as photo estimates with confidence, every item opens an editable review, and nothing is logged automatically. Not done yet: the ≥200-meal food-photo eval harness AI-07 requires, multi-photo, "fix with words", and a provider data-retention review. |
| D115 | Estimated one-rep max uses Epley, weight × (1 + reps ÷ 30), at the owner's choice (2026-11-15). The workout card shows it beside the best logged set, labelled "est. 1RM". | The formula and its tests already live in `TrainingCore.OneRepMax`; the app now links that package. One repetition returns the weight itself. Warm-ups and sets above 12 repetitions are left out, and logged effort (RPE) is not used yet. |

## Workout engine branch — 2026-10-27

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| WE01 | Use an isolated `codex/workout-engine` worktree based on `116d46a`; restrict changes to models/services/tests and handoff docs. | The owner explicitly reserved visual work for Claude. CI screenshots are published only by `astra/foundation`, preserving that shared evidence branch. |
| WE02 | Put pure metric validation/deadline values in existing CaliberCore; preserve the app's ExerciseMetricType API through an exhaustive raw-value bridge. | Imported TrainingCore expects resolved inputs and has unresolved M01/M02 differences; its e1RM/PR APIs remain unlinked. No new dependency or formula choice. |
| WE03 | Add optional SwiftData snapshots and per-kind independent counting flags; legacy completed rows keep weight × reps until explicit edit. | Avoid retroactively treating old duration/BW exercise rows as measured duration or captured bodyweight. BW snapshots retain the reading ID/time/value; copies clear observations and effort. |
| WE04 | Persist an absolute optional rest deadline with a 24-hour configurable maximum; record actual rest only at explicit next-set start. | Completing another set includes working time. No rest time is fabricated from a target expiry, skip or completion interval. Notifications/Live Activities remain integration work. |
| WE05 | Select previous performance by latest finished time before this workout, matching exercise, gym and metric. | A nil gym is a distinct scope; stable UUID tie-breaks avoid nondeterministic repeats. No future/active/incompatible history enters the previous column. |

## Custom exercise and menu preparation — 2026-10-27

| ID | Choice | Reason / consequence |
| --- | --- | --- |
| WE06 | Reuse one custom-exercise form in the library and workout picker, with a create action for empty search results. Save first, then select after the sheet closes. | The owner explicitly requested creating missing exercises; changes stay on the separate branch. Names are prefilled, Cancel writes nothing, exact normalized duplicate names cannot overwrite the existing list, and current creation uses the supported weight/reps editor. |
| WE07 | Add a ten-column UTF-8 CSV plus once-per-source/restaurant JSON metadata, converting into the existing importer input. | Entrées/sides/drinks/appetizers/desserts use existing categories; all nutrients must be explicit, unknown serving grams stay nil, rights validation is reused, and staging never activates FUEL-13 or overwrites the shipped catalog. |
| WE08 | Refresh the owner's local Xcode checkout through a separate preview branch and preserve local preference/catalog edits with backups. | The owner asked for the local build update while Claude continues remote visual work; no force-push or replacement of Claude's branch is needed. |

## LB01 — Native look-book alignment (2026-10-28)

Use the owner's 16-page PDF as a visual reference and keep all native interaction
and truthful data. Rounded scalable headings, inline profile actions, token-tinted
cards, compact chart cards and one expanded workout exercise approximate its
layout. Native pushed screens retain their back buttons. Preserve drafts in the
parent while cards collapse. Keep optional RPE/warm-up behind Set options, and
keep configured effort/warm-up visible. Two-decimal weight display is retained.
A source-only visual reference does not authorize fake food, doses, e1RM or
provider consensus. No schema or calculation change is required. Full material
on base cards was rejected after simulator comparison because it added gray;
existing opaque/high-contrast fallbacks remain in place. See LOOKBOOK_ALIGNMENT.

LB02: Decorative header symbols keep fixed artwork inside 44pt targets; range
controls use two columns at accessibility sizes so their labels do not split.
Text itself remains uncapped and scales with Dynamic Type.

## RV00 — Recording analysis before implementation (2026-10-28)

Treat the three owner-supplied clips as read-only feature/layout references.
Compare observations to connected app code, distinguishing partial screens from
isolated core packages. Keep original recordings/frames and private health,
account and payment details outside Git; store a generic timestamped review.
Visible menu items and promotional statements are not tested workflows. Record
ideas as proposals mapped to the existing brief, preserving P0/P1/P2 priorities,
calorie/privacy gates, and Caliber's Helios identity. No new calculation or
implementation is authorized by the review itself. See RECORDING_FEATURE_REVIEW.

## PP01 — Three-agent pass 2 ownership (2026-10-28)

The owner selected separate GitHub clones/branches. Codex owns goal storage,
routing, common verification and integration; Claude owns shared visual
components/Today/Progress presentation; Gemini owns food-entry convenience.
Freeze shared APIs and stable test IDs; role handoffs replace competing edits to
central planning docs during the pass. First slice is bounded to goals + visual
polish + food-entry convenience; no implicit P1 activation or P2 promotion. See
`docs/parallel/pass2/README.md`.


## GS01 — Draft-first guided nutrition setup (2026-10-28)

Reuse the current starting-energy engine, unchanged UserProfile read model and
local SwiftData container. Add a separate versioned NutritionGoalSetup entity
for explicit age/equation/input/target metadata. Save once after review; cancel
writes no health rows. Use an ephemeral fresh-welcome flag plus a local preference
to avoid enrolling existing users again. Tests use the runtime's isolated suite.
Retain full-precision canonical inputs and ungrouped locale text. Preserve the
original reference for unchanged weight targets; changing the goal clears them.
Legacy archive support is a documented export/cutover gate, not silently assumed.
No hosted, provider, licensed-menu or clinical-policy change.


## PP02 — Native integration of Claude visual delivery (2026-10-28)

Integrate Claude d956269 from its assigned branch, preserving its authorship and
file boundaries. Wire the standalone appearance preview in Codex-owned Settings
and keep the existing picker/test identifiers. Empty food messaging checks record
presence in the same seven-day buckets, not a zero nutrient total. Apply format,
run native unit/theme/AX5 flows and inspect fictional captures on macOS before
refreshing the local preview. This supersedes the handoff's native-untested
status only for the checks actually rerun and recorded by Codex.


## PP03 — Integrate peer food delivery; defer motion adoption (2026-10-29)

Merge Gemini 41b3985 after its dedicated-device handoff and independent source
review. Verify combined native food/recipe/goal/theme flows on Codex's Lookbook
QA before installing on the personal simulator. Preserve all local edits and
back up the app data container. Add new food files/suite to existing checks.
Claude 4de64f3 is compiled and its policy/audit tests run; do not wire new effects
on app screens until actual gradients/nested surfaces and system accessibility
modes are validated. Peak-opacity audit results alone do not establish contrast
across an improving shade's zero-opacity area. No token or data change is needed
for this local food update.


## V201 — Shared Lookbook V2 before native changes (2026-10-30)

Owner approved an eight-hour coordinated design/testing session, separate model
branches and the lookbook/handoff checkpoint first. Extend Graphite/Frost in an
additive design/lookbook-v2 directory. Freeze a synthetic shared fixture and
existing tokens. Codex owns Diary/shell/export, Claude four main boards, Gemini
responsive food flow/QA. Prefer opaque text surfaces while glass-gradient
contrast remains unresolved. iPhone comes first, then iPad/resizing and Frost
AI-assisted beta. Widgets/graphics are bounded studies; logo deferred; live
STK-06 gate unchanged. Session heartbeat has a fixed end and confirmed phone
receipt. See docs/parallel/lookbook-v2/README.md and SESSION.md.


## V202 - Review combined previews before native translation (2026-10-30)

Retain peer design authorship; Codex fixes combined flow/privacy issues in its
integration branch. Fully scaled metric roles replace viewport-based font caps.
Preview food selection and meal routing use frozen synthetic records. No real
nutrition engine or persistence is added. PDF comparisons preserve full scrollable
screens on tall spreads; HTML remains the semantic canonical source. Native
translation preserves fast logging and existing controls, rather than copying a
long HTML review literally. See V2 VERIFICATION and the native ownership pack.

## V203 - Centered native diary preserves List behavior (2026-10-30)

Retain native List sections, swipe deletion and existing edit/copy/repeat sheets.
Read saved UserProfile goals without writing defaults, and use a small tested
presentation metric for finite values, progress and above/remaining text. Keep
reported calories independent and all IDs intact. Use opaque row surfaces and
fully scaled text with stacked layouts; the ring is decorative and omitted at
accessibility sizes. Coordinate the narrow old FoodShortcuts test-helper fix
with Gemini instead of adding an otherwise unnecessary navigation bar.


## V204 - Preserve and review peer source on quota handover (2026-10-30)

Preserve Gemini's original dirty clone; port only the reviewed seven-file diff
into Codex integration, record its hash and keep peer claims distinct from native
verification. Existing Flash allowance is used only for honest handoff correction;
no overages or purchases. Codex owns all further food source work.

## V205 - Separate AX surface audits from earlier lazy-list scroll state

Audit each large-text food surface from a fresh fictional workspace, preserving
all hub/manual/review audits, target checks and separately exercised functional
save/cancel paths. Keep failing results and fixed reruns. Do not change app state,
skip assertions or call unvisited states verified to make a test green.


## V206 - Measure deep-row scaling when audit identity is evicted

Keep inherited system audits and their failures. A new offscreen Form-row audit
cannot resolve its AX identity during font checks; its generic findings remain
inconclusive. Verify the added deep-summary path with exact values, real default
versus AX height growth, visible bounds and inspected captures instead. Element
bounds alone are insufficient; manual review is required. This is not a blanket
waiver or an accessibility-certification claim. Independent read-only review
agreed with this limited strategy after environment handling is corrected.

## V207 - Consistent full-width review actions

Use the existing opaque review footer at every text size. Native toolbar primary
bounds were36pt even with48pt SwiftUI labels. A persistent full-width primary/
Cancel/Done bar gives explicit48pt targets and matches V2; existing IDs, guards,
keyboard controls, stored values and dismiss callbacks remain unchanged.


## V208 - Review footer owns bottom actions on pushed pages

Native testing showed the global floating tab bar intercepted Add. An outer
safe-area inset did not reach the pushed layout correctly. Register each rendered
review footer by a transient UUID through the existing SwiftUI environment style;
Root hides its floating bar until all tokens disappear. This works across
navigation hosting boundaries, preserves stacks and never writes app data.
Both pushed saving and modal cancel/reuse are verified. The central navigation
ownership exception is recorded in the native role pack.

## V209 — Readable native columns on wide windows (2026-10-31)

Keep the existing navigation and native List/ScrollView behavior, centered at a
maximum720pt content width and680pt floating navigation width. Food-review
controls share the content bound while their backdrop fills the window. This
avoids stretched rows without imposing a font limit or inventing a tablet-only
data path. Validate real orientation/state behavior separately from source
arithmetic; actual split-window and physical foldable checks remain distinct.
The owner resumed active work after the overnight limit; the expired automation
was deleted instead of silently extending unattended work.

## V210 — Centered Diary headers and swipeable nutrition summary (2026-11-01)

Center each Breakfast/Lunch/Dinner/Snack title with a concise recorded-item and
calorie line; retain visible Copy/Add food actions with 48pt minimum targets and
stack them when the available width or Dynamic Type requires it. The owner
explicitly requested centered meal headings, so that direction wins over the
peer preference for leading alignment. In the separate daily nutrition summary,
swipe only the value panel through Calories → Protein → Carbs → Fat. Keep named
metric buttons and previous/next controls as visible alternatives, expose the
selected page and adjustable actions to VoiceOver, and switch content without a
sliding animation. Keep the swipe away from diary entry rows so native delete,
edit and vertical scrolling remain intact. Use the existing totals and saved
goals only; do not infer meal targets, macro-derived calories or missing-macro
semantics. Claude's shared metric selector is the adopted pattern; Gemini's
per-meal Overview/Macros/Foods pager was not selected because it places paging
inside List sections with existing row gestures and would make meals harder to
compare. Phone widgets remain a design handoff only until a separate privacy and
data-sharing boundary is approved and verified.

## V211 — Treat supplied restaurant archive as review material (2026-11-01)

Inventory and validate the owner's Gemini ZIP on a separate branch. Its
official-public declarations do not satisfy the existing rights-review gate;
nutrition spot checks and a duplicate item ID also prevent a production-ready
claim. Preserve the original bytes outside Git and commit only reproducible
audit outputs and a correction queue. Do not raise importer limits, relabel
permissions or infer category/component/double-portion rules to make it pass.
Prioritize independently verified Chipotle and LongHorn subsets before broad
coverage. No schema or feature-flag changes are needed for this intake.

## V212 — Share reviewed label facts between name search and barcode lookup

Expose the immutable USDA Branded resource through bounded local name/brand
search without changing its schema/source bytes. Add a reviewed per-serving
label supplement with explicit GTIN/serving/source evidence for missing products
and known stale source records. Exact GTIN overrides precede the original source
and suppress its duplicate search result; old private logs never change.
Preserve reported calories and optional mass/volume. Incomplete or unreviewed
imports fail before publication. UPC-E camera support uses FoodCore's tested
symbology-aware expansion; manual eight-digit codes retain EAN-8 meaning. Source
review, local code tests, lookup coverage and camera optics are separate evidence.

## V213 — Reviewed native card paging and opt-in iPhone widget boundary

Claude owns the Today fuel pager; Gemini provides small/medium widget views and
independent Frost review; Codex owns contract/target/privacy/integration. Preserve
Diary row gestures and centered headings. Named controls, VoiceOver adjustment,
48pt targets and no autoplay accompany swipe. Peer reports are source proposals,
not proof. Codex fixed unsafe widget numeric casts, nonexistent palette tokens,
privacy accessibility leakage and impractical AX layouts before integration.

Widgets start neutral. Explicit opt-in exports only four daily nutrition totals
and freshness/day/timezone metadata through a protected, backup-excluded atomic
cache; no store, identifiers, HealthKit or Stack data. Hide Numbers/Demo/opt-out
clear that cache and request reload. Expiry is two hours or local midnight;
timezone or invalid values fail closed. AX widgets offer the full app instead of
clipping details. iOS controls rendered-snapshot refresh; no immediate-redraw or
locked-device guarantee is claimed. See IPHONE_WIDGETS.md for boundary review.

## V214 — Owner-approved Health activity adjustment above a confirmed allowance

The owner explicitly selected `base + max(0, active kcal - confirmed allowance)`.
Never infer allowance from the profile's activity multiplier. Reading and goal
adjustment require separate explicit actions; no default allowance or silent
enrollment. Request read-only Active Energy, never combine workout and resting
energy with it. Only today's displayed calorie goal changes; saved profile and
macro goals/past days remain intact. Missing/invalid/timezone-mismatched/older-
than-15-minute observations keep the base. Health values stay in memory and out
of shared widget files. Refresh on foreground return, manual action and every
five minutes while active; no background polling or network writes. Apple read
permission denial cannot be inferred from an empty query. Device results and
permission/provisioning remain separate from mock/simulator evidence.

## V215 — One authoritative Progress weight-unit preference

Use runtime.settings.massUnit in Progress form/chart/detail as already used by
Today and Settings. Save a newly selected form unit only after successful
check-in persistence; cancel, failed save and number-free note/photo saves do
not change it. Keep all stored pounds and conversion formulas unchanged. Adopt
a valid legacy progressWeightUnit choice once into FoundationSettings, because
older Settings saves also mirrored that key and a differing legacy value means
a later Progress selection. Persist progress.weightUnit.unified.v1 to make the
merge one-time; malformed strings preserve the canonical unit. The old key is a
compatibility mirror only. This reversible preference merge never migrates or
rewrites health records. See PROGRESS_UNIT_CONSISTENCY.md.

## V216 — Automatic December appearance, never an early manual theme

Owner requested a Christmas logo, minimal live falling flakes and a local iPhone
date gate. Default season is Gregorian December 1–31 in the current timezone,
repeating yearly; January 1 removes decoration and leaves the saved base theme
as before. No Christmas picker, early unlock, persisted seasonal flag, server or
account state. Clock/timezone changes and foreground/midnight refresh the single
observed model. Never change the phone clock, logging dates or health math.

Keep the seasonal effect in the shared background, not above controls/charts.
Use native six-arm paths, bounded at 22 flakes / 15fps; hidden/background views
stop scheduling animation. Accessibility/low-power and optional motion preference
use static sparse snow. Always read the OS Reduce Motion value; test fixtures
may only further reduce animation. Existing theme/text/data palette stays intact.
The seasonal dark/light logo is an in-app asset, not a silent alternate Home Screen
icon change. Physical smoothness/power checks remain separate from source bounds
and native simulator verification. Read SEASONAL_APPEARANCE.md.

## V217 — Consumable widget navigation, preserving open drafts

A native URL test proves that selecting Fuel alone retains the pushed Food
Library. Use an ephemeral request, processed by Diary only when safe, to return
to today's date and optionally open editable food search. Keep the TabView and
stores alive. One type-erased Fuel path owns Library branches; a first attempted
pair of nested typed paths crashed in QA and was replaced before integration.
Defer while an add/edit/copy/repeat sheet, pushed Library branch, Profile, Quick
Log or shared check-in form is active. Repeated Add retains current search/review
values. A pending request is consumed on safe dismissal/root return and cleared
when Demo/number-free mode activates. Never persist navigation requests, insert
records from a URL, dismiss an unsaved form to satisfy a link, or enable widget
sharing as a side effect. Runtime evidence and limits are in
parallel/integrated-iphone/VERIFICATION.md.

## V218 — Split celebration sparks for older Swift compiler type checking

Render each celebration spark through a private SwiftUI subview so Xcode 26.6
can type-check the keyframe animator. Preserve the existing radius, color,
rotation, scale, offset and opacity calculations exactly. This is a compile
compatibility change only; it does not alter animation behavior or health data.

## Weekly review beta

- Store day review marks on this device by local civil date. A diary with no
  entries displays as empty. A logged date without a mark is unreviewed.
- Review the same lift and gym over 28 or 56 local dates ending on the
  selected workout's start date. Sessions on one date share its diary.
- Test one UTF-8 Caliber diary CSV format while collecting tester export
  examples. Require stable IDs and a preview before importing valid rows.
- Make Today's last seven dates open a separate Fuel sheet so an open Fuel
  navigation path is preserved. Treat seven days as a display window while
  the owner considers the storage policy.
