# Backlog and delivery map

## Weekly review beta follow-up

- Observe meal-prep and barcode tasks on real packages and compare repeat
  logging time with each tester's usual workflow.
- Test interpretation of diary coverage and repeat use of Training Block Review.
- Select one third-party diary export format using beta testers' actual files.
  The current CSV pilot uses the documented Caliber layout.

## Lifter workflows — 2026-11-28

Reusable lifting and rest presets can be pinned to a date and compared with
actual logs. Scheduled or automatic goal changes remain open under FUEL-21.
FUEL-05 also supports saving exact restaurant builds. Use the
[product discovery beta tasks](parallel/feature-discovery/PRODUCT_DISCOVERY.md)
to assess comprehension and repeat use.

## Beta checkpoint — 2026-11-02

Release branch integrates the reviewed QA view/test changes and approved Home
Screen icon. All 260 app tests and 20 distinct focused UI cases pass; this does
not replace the earlier broad 82/91 result. CI now accounts for all 24 reviewed
fixture suites across four balanced disposable-simulator shards; cloud results
remain pending. See parallel/release-beta/SESSION.md. Hardware archive packaging,
signing identity/team, physical camera/Health/widget evidence, minimum-iOS runtime
checks and existing release reviews remain separate gates. Unattributed layout
warnings remain open. No P0 requirement is promoted to complete by this checkpoint.

## Seasonal appearance checkpoint — 2026-11-01

Automatic local-date Christmas decoration and dark/light logo variants are
implemented on `codex/seasonal-christmas`. December/January/timezone and native
motion/static checks pass; see SEASONAL_APPEARANCE_VERIFICATION.md. Remaining:
physical-device smoothness/battery and minimum-supported-iOS visual checks.
Home Screen icon replacement is outside this delivery. Widget gallery/privacy/
deep-link review and real Health permission/source reconciliation remain open;
these are not implied by seasonal UI verification.

## Integrated iPhone checkpoint — 2026-11-01

Widget URL routing and display-only kcal/kJ conversion have native QA on
`codex/integrated-iphone-qa`; see
parallel/integrated-iphone/VERIFICATION.md. Claude Opus 5.5 delivered energy
display changes; Gemini 3.8 Flash Medium delivered a read-only Frost/large-text
review after Gemini 4 Argon hit its existing quota. No overage was enabled.
The review closes the stale Diary-clipping claim, records the confirmed holiday
logo background issue, and prioritizes accessible disabled actions. Physical
widget sizing/redaction, real Health permission/source overlap, camera capture
and physical-device animation/battery remain open.

The historical broad regression exposed three `FoodShortcutsUITests` failures
from lazy-list scrolling and a stale route assertion. All three now pass in the
focused `/tmp/caliber-foodshortcuts-final.xcresult` run; the related Dinner/oats
review path passes in `/tmp/caliber-food-entry-oats-lazyfavorite.xcresult`, and
all 244 app unit tests pass in `/tmp/caliber-unit-final.xcresult`. The entire
22-case UI batch has not been rerun after these focused corrections; keep that
as the remaining broad-regression check before treating this QA branch as fully
green.

Next visual QA items: re-export both Christmas logo variants with transparency;
test opaque Frost navigation backgrounds at mid-scroll before applying them;
improve the disabled manual-food Save explanation after an AX5 QA check. The
Food Search favorite action now uses the active Helios accent token.

223 traceability rows: 211 explicit brief IDs plus 12 local subclause/integration IDs. 81 P0, 116 P1, 26 P2. Priorities are preserved; inclusion in a phase does not promote a P1 feature.

## Responsive V2 checkpoint — 2026-10-31

Compact375pt and tablet820/1180pt native rotation, readable column/navigation
bounds, single-food-save and XXXL/AX5 workout drafts are verified in
parallel/v2-responsive/VERIFICATION.md. This supersedes the earlier unverified
compact-Train width note only for those scenarios. Actual iPad window resizing,
native320pt/minimum-iOS/physical/foldable checks and independent Frost beta remain
pending. Keyboard invalid-frame and the deep-row audit limitation stay open.
Widget/original graphics plans remain plans; live calculator/provider gates stay
unchanged. No all-P0 or release-complete claim.


All listed acceptance tests are planned. Full P0 table/screen/test mappings are in REQUIREMENTS.md and architecture/requirements.json. P1 flags default off; P2 is not implemented. Cross-domain privacy gates apply even when a feature is enabled.

## P0

| ID | Phase | Feature | Current status |
|---|---|---|---|
| TRN-01 | 2 | ≥ 600 seeded exercises (target 800+) | partial-prototype |
| TRN-02 | 2 | Unlimited custom exercises (free tier) | partial-prototype |
| TRN-03 | 2 | Metric types | partial-prototype |
| TRN-04 | 2 | Search/filter | partial-prototype |
| TRN-10 | 2 | Start from | partial-prototype |
| TRN-11 | 2 | Set row | partial-prototype |
| TRN-12 | 2 | Auto-fill the next set from the previous set or plan target; "copy last set"; "fill remaining"; swipe to delete/duplicate; long-pr | not-implemented |
| TRN-13 | 2 | Set types (color + glyph) | partial-prototype |
| TRN-14 | 2 | Supersets, giant sets, circuits | not-implemented |
| TRN-15 | 2 | Notes | not-implemented |
| TRN-16 | 2 | Mid-workout edits | not-implemented |
| TRN-17 | 2 | Live header | partial-prototype |
| TRN-18 | 2 | Finish flow | partial-prototype |
| TRN-19 | 2 | Bodyweight auto-attached from the latest weigh-in for BW-based exercises and relative-strength math | not-implemented |
| TRN-30 | 2 | Rest timer | not-implemented |
| TRN-31 | 2 | Plate calculator | not-implemented |
| TRN-32 | 2 | Warm-up generator from the top working set (default ramp 40%×8, 60%×5, 75%×3, 90%×1; editable templates; respects the plate invent | not-implemented |
| TRN-33 | 2 | 1RM and rep-max tools | not-implemented |
| TRN-40 | 2 | Routines | not-implemented |
| TRN-41 | 2 | Scheduling | not-implemented |
| TRN-50 | 2 | PR engine, evaluated live on ✓ and recomputed on edit/delete | not-implemented |
| TRN-51 | 2 | Per-exercise records table (rep-max grid, best e1RM/set/session, dates) and a records timeline | not-implemented |
| TRN-60 | 2 | Taxonomy of ≥ 18 regions | not-implemented |
| TRN-61 | 2 | Set-counting mode (user setting) | not-implemented |
| TRN-62 | 2 | Weekly volume per muscle (sets, tonnage, frequency) versus target bands (MEV/MAV/MRV or custom; common hypertrophy default ~10-20  | not-implemented |
| TRN-63 | 2 | Muscle heat map on a front/back body figure | not-implemented |
| TRN-70 | 2 | History as list + calendar; filter by exercise/muscle/routine; note search; edit/delete with automatic PR/stat recompute | partial-prototype |
| TRN-71 | 2 | Per-exercise stats page (charts in §3) plus a full session table | not-implemented |
| TRN-72 | 2 | Compare a workout with last time, best, and the average of the last N | not-implemented |
| TRN-92 | 2 | Full CSV/JSON export of all training data | not-implemented |
| VZ-T1 | 1 | Macro rings | not-implemented |
| VZ-T2 | 1 | Training card | not-implemented |
| VZ-T4 | 1 | Weight tile | not-implemented |
| VZ-T5 | 1 | Week strip | not-implemented |
| VZ-T7 | 1 | Hydration | not-implemented |
| VZ-W1 | 2 | e1RM trend (hero) | not-implemented |
| VZ-W2 | 2 | Best set per session | not-implemented |
| VZ-W3 | 2 | Session volume | not-implemented |
| VZ-W4 | 2 | Rep-max grid | not-implemented |
| VZ-W9 | 2 | Session summary | not-implemented |
| VZ-W10 | 2 | Previous vs current | not-implemented |
| VZ-W12 | 2 | Weekly sets per muscle | not-implemented |
| VZ-W13 | 2 | Muscle heat map (hero) | not-implemented |
| VZ-W19 | 2 | Training calendar | not-implemented |
| VZ-F1 | 4 | Day macros | not-implemented |
| VZ-F2 | 4 | Calorie bars | not-implemented |
| VZ-F3 | 4 | Macro split | not-implemented |
| VZ-F5 | 4 | Weight vs calories | not-implemented |
| VZ-F7 | 4 | Adherence calendar | not-implemented |
| VZ-B1 | 4 | Weight | partial-prototype |
| VZ-S1 | 6 | Dose timeline | not-implemented |
| VZ-S2 | 6 | Adherence | not-implemented |
| VZ-S6 | 6 | Injection-site map | not-implemented |
| VZ-S7 | 6 | Inventory gauges | not-implemented |
| VZ-S9 | 6 | Symptoms | not-implemented |
| FUEL-01 | 4 | Instant search (offline recents, favorites, frequent), copy yesterday / copy meal, quick-add kcal/macros, custom foods, barcode, m | partial-prototype |
| FUEL-02 | 4 | Food-database layer with a canonical schema | partial-prototype |
| FUEL-03 | 4 | Serving UX | partial-prototype |
| FUEL-04 | 4 | Custom foods and recipes | partial-prototype |
| FUEL-05 | 4 | Saved meals/templates, day cloning, planned vs eaten | partial-prototype |
| FUEL-06 | 4 | Water, caffeine, alcohol (units + kcal), non-peptide supplements — quick log | not-implemented |
| FUEL-07 | 4 | Per-meal notes, hunger/mood tags, photos | partial-prototype |
| FUEL-20 | 4 | Target setup | partial-prototype |
| FUEL-21 | 4 | Day types | partial-prototype |
| STK-01 | 6 | Compounds | partial-prototype |
| STK-02 | 6 | Protocols | partial-prototype |
| STK-03 | 6 | Schedule engine | partial-prototype |
| STK-04 | 6 | Dose log | partial-prototype |
| STK-05 | 6 | Reminders | not-implemented |
| STK-06 | 6 | Reconstitution and draw calculator — math only; it never suggests a dose | not-implemented |
| STK-07 | 6 | Inventory | partial-prototype |
| STK-08 | 6 | Injection-site tracking | not-implemented |
| STK-09 | 6 | Side effects and symptoms | not-implemented |
| BODY-01 | 4 | Weigh-ins (manual, Health sync, smart-scale CSV), EWMA trend, goal, rate of change, projected date; tags (post-travel, illness…) | partial-prototype |
| BODY-02 | 4 | Measurements | not-implemented |
| BODY-07 | 4 | Safety rails (BMI/rate caps, hide-numbers mode, ED-sensitive defaults) — §11 | partial-prototype |
| PLAT-01 | 1 | Onboarding to first value in ≤ 90 s | not-implemented |
| PLAT-02 | 1 | Settings | partial-prototype |
| PLAT-03 | 1 | Accounts and sync | not-implemented |
| PLAT-04 | 1 | Data portability | not-implemented |
| FUEL-INT-01 | 4 | Health weight and steps integration (§4.4 unnumbered P0) | not-implemented |

## P1

| ID | Phase | Feature | Current status |
|---|---|---|---|
| TRN-05 | 3 | Exercise page | not-implemented |
| TRN-06 | 3 | Gym profiles | not-implemented |
| TRN-20 | 3 | Plan targets shown inline (e | not-implemented |
| TRN-21 | 3 | Backfill past workouts with a date picker; paste or speak "squat 100x5x3, bench 80x8x3" → parsed rows with confirmation | not-implemented |
| TRN-22 | 3 | Unilateral L/R logging; dumbbells logged per hand, with an optional "count both hands" tonnage setting (default off) | not-implemented |
| TRN-23 | 3 | Cardio/conditioning | not-implemented |
| TRN-34 | 3 | Calculators | not-implemented |
| TRN-35 | 3 | Stopwatch; isometric-hold timer; EMOM/Tabata/AMRAP timers (shared with TRN-23) | not-implemented |
| TRN-36 | 3 | Energy-expenditure estimate per session (MET/HR/RPE blend), labeled as an estimate; writes to Health when permitted | not-implemented |
| TRN-42 | 3 | Program builder (weeks × days × exercises × progression rules) with generic templates — PPL, upper/lower, full-body, body-part spl | not-implemented |
| TRN-43 | 3 | Progression engine, per exercise and selectable | not-implemented |
| TRN-44 | 3 | Mesocycle manager (RP-style volume landmarks) | not-implemented |
| TRN-45 | 3 | Stall detection | not-implemented |
| TRN-46 | 3 | Deload scheduler and fatigue flags (same load needing a higher RPE, falling reps, poor sleep/HRV, rising soreness) | not-implemented |
| TRN-47 | 3 | Injury mode | not-implemented |
| TRN-52 | 3 | Strength standards | not-implemented |
| TRN-53 | 3 | Goals | not-implemented |
| TRN-54 | 3 | Consistency | not-implemented |
| TRN-64 | 3 | Recovery estimate per muscle from volume, proximity to failure, soreness feedback, and sleep/HRV where available; ready/recovering | not-implemented |
| TRN-65 | 3 | Balance analytics | not-implemented |
| TRN-73 | 3 | Weekly/monthly/yearly training reports; shareable "Year in Lifting" recap | not-implemented |
| TRN-74 | 3 | Typo guards | not-implemented |
| TRN-80 | 3 | Apple Watch app (SwiftUI) | not-implemented |
| TRN-81 | 3 | HealthKit / Health Connect | not-implemented |
| TRN-82 | 3 | Widgets (next workout, weekly sets ring, streak), Live Activities, App Intents/Shortcuts ("Start Push Day", "Log set"), Control Ce | not-implemented |
| TRN-93 | 3 | Import from Strong, Hevy, StrengthLog, Fitbod and JEFIT CSVs with a column-mapping and exercise-matching screen and a dry-run summ | not-implemented |
| VZ-T3 | 7 | Stack card | not-implemented |
| VZ-T6 | 7 | Consistency tiles | not-implemented |
| VZ-T8 | 7 | Readiness tile | not-implemented |
| VZ-T9 | 7 | Insight of the day | not-implemented |
| VZ-T10 | 7 | Layout editor | not-implemented |
| VZ-W5 | 3 | Load–rep scatter | not-implemented |
| VZ-W6 | 3 | Intensity and rep-range distribution | not-implemented |
| VZ-W7 | 3 | RPE-at-load trend | not-implemented |
| VZ-W8 | 3 | Rep decay and rest | not-implemented |
| VZ-W11 | 3 | Density trend | not-implemented |
| VZ-W14 | 3 | Muscle × week grid | not-implemented |
| VZ-W15 | 3 | Frequency per muscle | not-implemented |
| VZ-W16 | 3 | Balance | not-implemented |
| VZ-W17 | 3 | Volume load by week | not-implemented |
| VZ-W18 | 3 | Mesocycle overlay | not-implemented |
| VZ-W20 | 3 | PR wall / timeline | not-implemented |
| VZ-W21 | 3 | Strength-standards ladder | not-implemented |
| VZ-W22 | 3 | Powerlifting total and points | not-implemented |
| VZ-W23 | 3 | Relative strength | not-implemented |
| VZ-W24 | 3 | Cumulative tonnage | not-implemented |
| VZ-W25 | 3 | Plan adherence | not-implemented |
| VZ-W27 | 3 | Weekly report card | not-implemented |
| VZ-F4 | 4 | Energy balance | not-implemented |
| VZ-F6 | 4 | Adaptive expenditure | not-implemented |
| VZ-F8 | 4 | Micronutrients | not-implemented |
| VZ-F9 | 4 | Protein distribution | not-implemented |
| VZ-F11 | 4 | Top contributors | not-implemented |
| VZ-F12 | 4 | Hydration, caffeine, alcohol | not-implemented |
| VZ-F13 | 4 | Limits | not-implemented |
| VZ-F14 | 4 | Training vs rest day intake | not-implemented |
| VZ-F15 | 4 | Weekly calorie budget | not-implemented |
| VZ-F16 | 4 | Health score | not-implemented |
| VZ-F17 | 4 | Diet-phase timeline | not-implemented |
| VZ-B2 | 7 | Composition | not-implemented |
| VZ-B3 | 7 | Measurements | not-implemented |
| VZ-B4 | 7 | Progress photos | partial-prototype |
| VZ-B5 | 7 | Sleep / HRV / RHR | not-implemented |
| VZ-B6 | 7 | Steps and active energy | not-implemented |
| VZ-B7 | 7 | Rate-of-change gauge | not-implemented |
| VZ-B8 | 7 | Lean-mass preservation | not-implemented |
| VZ-S3 | 6 | Estimated active level | not-implemented |
| VZ-S4 | 6 | Cumulative and weekly dose | not-implemented |
| VZ-S5 | 6 | Cycle / titration Gantt | not-implemented |
| VZ-S8 | 6 | Cost | not-implemented |
| VZ-S10 | 6 | Biomarkers | not-implemented |
| VZ-S11 | 6 | Outcome overlays | not-implemented |
| VZ-S12 | 6 | Check-ins | not-implemented |
| VZ-X1 | 7 | Master Timeline (hero) | not-implemented |
| VZ-X2 | 7 | Correlation explorer | not-implemented |
| VZ-X3 | 7 | Weekly "State of You" | not-implemented |
| VZ-X4 | 7 | Phase comparison | not-implemented |
| VZ-X5 | 7 | Goals dashboard | not-implemented |
| VZ-X7 | 7 | Annual recap | not-implemented |
| VZ-X8 | 7 | Clinician/coach report | not-implemented |
| VZ-X9 | 7 | Dose-cycle overlay | not-implemented |
| FUEL-10 | 5 | Photo scan → items + estimated grams + confidence | partial-prototype |
| FUEL-11 | 5 | Barcode + label | partial-prototype |
| FUEL-12 | 5 | Voice/text | partial-prototype |
| FUEL-13 | 5 | Restaurants | partial-prototype |
| FUEL-22 | 4 | Adaptive targets (your own implementation, MacroFactor-inspired) | not-implemented |
| FUEL-23 | 4 | Per-meal targets (protein distribution), grams-or-% toggle, net carbs | not-implemented |
| FUEL-24 | 4 | Micronutrient targets by age/sex (RDA/AI/UL; cite NIH/NASEM), supplements included, UL flags worded neutrally | not-implemented |
| FUEL-25 | 4 | GLP-1 support mode | not-implemented |
| FUEL-26 | 4 | Intermittent fasting | not-implemented |
| FUEL-28 | 4 | Health score (0-10, transparent) | not-implemented |
| STK-10 | 6 | Estimated active level | partial-prototype |
| STK-11 | 6 | Bloodwork and biomarkers | not-implemented |
| STK-12 | 6 | Clinician/coach report (PDF/PNG) | not-implemented |
| STK-13 | 6 | Cost tracking | not-implemented |
| STK-14 | 6 | General medication/supplement tracking on the same engine ("my stack" view) | not-implemented |
| STK-15 | 6 | Check-ins | not-implemented |
| STK-20 | 6 | Privacy and discretion | partial-prototype |
| BODY-03 | 7 | Progress photos | partial-prototype |
| BODY-04 | 7 | Sleep, HRV, resting HR, steps and active energy from Health/wearables (read-only); a transparent readiness composite (documented w | not-implemented |
| AI-01 | 5 | Universal Logger | not-implemented |
| AI-02 | 7 | Grounded coach chat | not-implemented |
| AI-03 | 7 | Weekly review (VZ-X3) | not-implemented |
| AI-06 | 5 | Safety layer | not-implemented |
| AI-07 | 5 | Engineering controls | not-implemented |
| PLAT-05 | 8 | Widgets, Live Activities, Shortcuts, Control Center controls and Watch complications (see TRN-80 | not-implemented |
| PLAT-06 | 8 | Notification framework | not-implemented |
| PLAT-07 | 8 | Subscriptions via RevenueCat | not-implemented |
| PLAT-08 | 8 | Observability | not-implemented |
| PLAT-09 | 8 | Support | not-implemented |
| FUEL-04.PHOTO_RECIPE | 4 | Photo-to-recipe and nutrition-label OCR | not-implemented |
| STK-01.REFERENCES | 6 | Cited neutral compound reference list | not-implemented |
| STK-07.GS1 | 6 | GS1 DataMatrix inventory scan | not-implemented |
| PLAT-04.IMPORTERS | 8 | Mapping/dry-run importers and streaming Apple Health XML | not-implemented |
| FUEL-INT-02 | 4 | Diet/allergen tags, glycemic metrics, widgets, share extension and nutrition CSV/PDF | not-implemented |
| FUEL-INT-04 | 4 | Health nutrition/water write and active-energy read (proposed priority; untagged clause) | not-implemented |

## P2

| ID | Phase | Feature | Current status |
|---|---|---|---|
| TRN-07 | Later | Video library with loop/slow-mo; opt-in on-device form check (AI-05) | backlog |
| TRN-24 | Later | Hands-free voice logging via App Intents/Siri | backlog |
| TRN-48 | Later | AI program generator and "I only have 30 minutes" workout compressor (§7) | backlog |
| TRN-49 | Later | Competition prep | backlog |
| TRN-83 | Later | Strava export; Garmin/Whoop/Oura via an aggregator; BLE heart-rate straps; barbell-velocity sensors | backlog |
| TRN-90 | Later | Follow/feed/kudos, shared routines, opt-in standards leaderboards, challenges, live training-partner session | backlog |
| TRN-91 | Later | Coach mode | backlog |
| VZ-W26 | Later | Time-of-day performance | backlog |
| VZ-F10 | Later | Meal timing | backlog |
| VZ-F18 | Later | Peri-workout nutrition | backlog |
| VZ-X6 | Later | "What changed?" | backlog |
| VZ-X10 | Later | Recomp scoreboard | backlog |
| FUEL-14 | Later | Smart suggestions | backlog |
| FUEL-27 | Later | Meal planner + grocery list | backlog |
| STK-16 | Later | PK helpers | backlog |
| STK-17 | Later | Travel mode (timezone plan, packing-checklist notes); partner/caregiver read-only reminders with consent; "protocol review" summar | backlog |
| BODY-05 | Later | Optional cycle-tracking import from Health to contextualize training/nutrition | backlog |
| BODY-06 | Later | Tape-based body-fat estimators, labeled as estimates | backlog |
| AI-04 | Later | Program generator and workout compressor (goals, days, equipment, injuries, priorities → editable routines with rationale) | backlog |
| AI-05 | Later | Opt-in on-device form analysis (pose estimation); no video upload by default | backlog |
| PLAT-10 | Later | Web companion (read-only dashboards, import/export), Android parity, tablet/iPad layouts, public API/webhooks and Google Sheets ex | backlog |
| TRN-80.WEAROS | Later | Wear OS client | backlog |
| STK-11.LAB_OCR | Later | Lab PDF OCR with confirmation | backlog |
| STK-11.CLINICAL_RECORDS | Later | Apple Health Clinical Records | backlog |
| STK-12.SECURE_LINK | Later | Expiring consented report link | backlog |
| FUEL-INT-03 | Later | CGM glucose overlay | backlog |

## Dependencies and unresolved scope

- TRN-10 P0 mentions an AI start; AI program generation is P2. Program-day storage is included; the AI start cannot be called complete or faked before its dependency/scope is approved.
- P0 TRN-17/30 and STK-04/05 need a subset of platform hooks that are broadly tagged P1 elsewhere. Deliver their required subset with the P0 feature; optional Watch/platform breadth stays flagged.
- TRN-63 estimated recovery depends on TRN-64 P1. Sets/tonnage/recency are P0; recovery mode remains disabled pending its reviewed engine.
- Safety prerequisites from BODY-07, adult gating, hide-numbers and private storage precede sensitive flows, even where full onboarding/privacy polish is listed later.
- Phase 1 Android execution conflicts with the native alternative and PLAT-10 P2. Proposed owner amendment: native iOS first, Kotlin/Compose later.
- §3 asks <150ms first paint over five years; §10.2 allows <400ms for five years. Use <150ms as the stricter target; report both thresholds and never silently relax it.
- FUEL-INT-04 priority is an explicit proposal for an untagged clause; phase-4 Health writing scope still needs confirmation before implementation.
- P0 ports and account flows have planned contracts; backend provisioning, auth entitlements, RLS and live multi-device verification remain Phase 1 gates.
- Release of the calculator requires qualified policy eligibility; no public release, entitlement or approved medical status is claimed.

## Foundation follow-through (P0 dependencies, not deferred to P2)

- PLAT-03: configure owner-approved Supabase project/region; wire consent, hosted login/logout/revocation, account recovery/delete, live domain adapters, uploads and foreground/background sync. Verify two actual clients, conflicts, interruption/retry, region and encrypted backup recovery.
- PLAT-03 deployment checkpoint (2026-10-10): approved DEV schema/gateway deployed. Hosted catalog, simulated-claim isolation/rollback, key-free HTTP rejection and eighteen positive signed-token auth/isolation criteria pass. Two owner-authorized fictional accounts and synthetic notes remain in DEV; issued sessions were logged out and temporary passwords discarded. Close or deliberately implement signup, verify gateway abuse controls/shared-IP handling, CAPTCHA integration and provider logging before activation. See HOSTED_DEPLOYMENT_VERIFICATION.md.
- PLAT-03 safeguards checkpoint (2026-10-11): general signup closed; database-backed sign-in/refresh guard deployed and verified with concurrent calls and genuine sessions. Consent, recovery/delete, direct-provider bot protection, scheduled security-counter retention and provider logging/backup policies remain activation/release gates. No per-device/IP, WAF or complete retention claim. See AUTH_HARDENING_VERIFICATION.md and ADR-007. Four fictional QA accounts/notes now remain in DEV; their temporary passwords were discarded and issued sessions logged out.
- PLAT-03 account lifecycle checkpoint (2026-10-12): optional permission and local withdrawal, recovery-code client/server flow and password-confirmed hosted self-deletion implemented; migration 004 and exact gateway deployed. Twelve live lifecycle criteria and hosted cleanup pass for one new disposable fixture, now deleted; the four earlier QA accounts remain. Recovery HTML is prepared but hosted SMTP/template setup and actual delivery/reset are pending. App activation remains off; provider bot/logging/retention gates and separately consented personal domain sync are still open. See ACCOUNT_LIFECYCLE_VERIFICATION.md and ADR-008.
- PLAT-03: finish normalized SwiftData→GRDB mapping and photo-vault protections; restore rehearsal and approval before irreversible cutover. Current archive proves lossless rehearsal only.
- PLAT-03 local restore checkpoint (2026-10-13): saved/reopened legacy archive now reconstructs all 15 current model types in a separate memory container with exact rows/relationships/photos and strict failure checks. This closes the legacy graph-mapping rehearsal only; normalized GRDB persistence, restart durability, vault encryption and live cutover remain open. Owner deferred email setup in favor of local work. See LOCAL_RESTORE_VERIFICATION.md and ADR-009.
- PLAT-02: audit every dynamic string and accessibility phrase; translate only when reviewed. Verify chosen decimal formats in existing entry forms as well as new package parsing.
- PLAT-02 / §10.2: execute iOS17 runtime/device checks, largest Dynamic Type/VoiceOver, every-chart image baselines and required physical-device performance/coverage budgets.
- §12 Phase1: run hosted CI after connecting the intended remote; local Xcode27 verification does not establish the Xcode16.4 CI result.
- §11: encrypted Stack store, private attachment vault, consent/lock/region/store gates and qualified policy review precede real Stack capture. Simulation markers do not satisfy these requirements.

These entries preserve the existing requirement priorities. They are unfinished Foundation/release gates, not completed or newly optional features.

## Food/data checkpoint — 2026-10-14

- FUEL-01/02/03 are **partially implemented**: 311 offline USDA foods, explicit gram review, personal macro overrides and native/manual barcode capture. Remaining P0 scope includes production packaged-food coverage, recents/frequency/favorites/copy flows, broader serving units and structured canonical source metadata. Do not mark the full requirements complete.
- Optional OFF adapter is fixture-tested and defaults off. Resolve the pending provider/reuse choice, real contact User-Agent, official usage setup and release obligations before live requests. Review coverage using authorized real products; current parser requires explicit total carbs and may reject many records. No offline packaged-product cache or label OCR yet (FUEL-11 P1 remains flagged).
- Restaurant tooling now supports adding local restaurants plus existing custom menu create/edit/delete, categorized browsing, improved search and official-source links. New official restaurant table imports remain pending reuse permission/licensed source; sample menus are not production coverage (FUEL-13 P1 remains flagged).
- PLAT-03 normalized rehearsal maps all 15 models into a separate GRDB target and reconciles exact typed values. Unknown serving grams remain compatibility rows, not fabricated canonical nutrients/log grams. Finish canonical app repositories/read-model integration, protected attachments/backup and migration review before live cutover.
- Verify native camera permission denial/retry, real barcode decoding, rotation, background/interruption and accessibility on a physical iPhone. Simulator manual capture is not a hardware-camera pass.
- Email sender and delivery/reset verification remain deferred per the owner's explicit instruction. No hosted account/sync activation occurred in this checkpoint.

## Food reuse checkpoint — 2026-10-14

- FUEL-01 local recents, frequency, favorites and reviewed day/meal copying are now implemented. Diary Add opens unified search with its selected meal/date; repeat review defaults to the last quantity. Quick-add polish, custom meal-slot times and broader serving/database coverage remain P0 work; this does not close all FUEL-01/02/03/05 scope.
- FUEL-03 supports g, weight oz and explicit source portions. Unknown-mass servings remain multipliers. Slider interaction, household measures, density, yield factors and volume conversions remain; conversions need truthful source metadata; do not infer them.
- Favorite keys are separate device preferences and are not included in the legacy model archive. Full preference portability, source-version/removal reconciliation and account-specific migration remain open with the protected export/import work.
- Native camera/iOS17 runtime, largest accessibility size/VoiceOver and physical-device/large-history budgets remain pending. The existing simulator numeric-keyboard layout warning is tracked; no warning-free-runtime claim.
- No new food dataset or restaurant import occurred here. Live barcode provider/contact/terms setup, licensed restaurant coverage and email delivery configuration stay pending. Source 311-food USDA catalog and restricted default online configuration are unchanged.

## Expanded public database checkpoint — 2026-10-14

- FUEL-02 production search now uses a separate read-only indexed SQLite catalog: **8,104 foods** (311 Foundation April 2026 + 7,793 SR Legacy April 2018), source manifests and canonical per-100g macro fields. The original 311 records retain IDs/values; personal logs remain separate. Full micronutrient normalization, source-update/removal reconciliation, structured private corrections, packaged coverage and error reporting remain unfinished P0 scope.
- FUEL-03 offers **14,792 source-defined household measures** where USDA supplies the complete measure's gram weight. Exact preparation and historical-source labels remain visible; saved measure text/grams stay in personal serving descriptions. Arbitrary cup/ml/density/yield conversion, slider UX and structured entered-unit migration are still open.
- FUEL-01 favorite allowlist now includes SR Legacy while preserving Foundation and personal keys. Broader source-backed favorites portability and account ownership remain open.
- Historical restaurant/branded names present in SR Legacy are source reference foods, not an integrated current menu or barcode database. FUEL-13 licensed/current menu coverage and live barcode provider/contact/usage setup remain pending. No OFF or commercial records imported.
- Catalog initialization is shared/off-main; Debug macOS source-reader timing is recorded in FOOD_DATABASE_VERIFICATION.md. Physical-device first-paint/search budgets, minimum-OS runtime and full accessibility checks remain unverified. No full FUEL/Phase-1 completion claim.

## Packaged barcode checkpoint — 2026-10-15

- Initial barcode coverage now includes50,000 USDA Branded records(42,401g and7,599mL bases) in a separate offline catalog. It is a bounded editorial/freshness subset; full worldwide/current-label coverage is not established.
- Native/manual capture → local lookup → reviewed serving/macros → independent diary snapshot is implemented. Source mL stays volume-only; missing products retain manual entry. Physical camera/device/minimum-OS checks remain open.
- The separately gated OFF adapter remains configured pending. No remote requests, provider account/API key or real barcode transmission were activated. Future server-backed coverage/source refresh/contact/terms choices remain separate work.
- Existing generic8,104-food/14,792-portion database and all private schemas remain intact. Global name search across packaged records, labelOCR, structured source-update reconciliation and micronutrients remain open.

## Restaurant data follow-through — 2026-10-15

- Obtain a permitted current chain dataset or actual restaurant permission, retain its rights evidence and source/retrieval dates, and validate real-label/menu samples before enabling FUEL-13.
- Prepared importer supports flat categorized servings. Licensed component/modifier/version updates, broad menu search, source removal/update reconciliation and structured personal provenance remain open.
- Existing sample menus are still samples; an empty production registry is not restaurant coverage. Fictional examples must never be relabeled approved or used as a real meal.

## Reusable-meal checkpoint — 2026-10-24

- A draft-first recipe builder now combines offline USDA foods, My Foods, and manually entered portions. It calculates batch/per-serving totals and measured cooked-gram portions without inventing mass, yield, or retained nutrients; review `RECIPE_VERIFICATION.md` for evidence and limits.
- Saved recipes can be edited/deleted independently from previously logged diary snapshots. The calculator/editor path is tested; iOS simulator UI rerun, physical-device checks, and broader FUEL-04 acceptance remain separate gates.
- The next restaurant step still needs a current menu dataset or documented permission, rights evidence, and validated samples before FUEL-13 can be enabled.

## Native theme integration — 2026-10-25

- Graphite/Frost now apply to native screens through the imported Helios package, including food/restaurant forms, scanner controls, Profile, Train, and Progress. This does not implement the remaining full look-book interactions, floating Quick Log, or all P0 charts.
- Physical iPhone camera/rendering/VoiceOver checks and iOS 17 execution remain open. Keep simulator evidence distinct from device or release certification.
- Foundation history is now published on `astra/foundation` (verified 2026-10-26). Native theme verification and remaining accessibility/device gates are tracked in `THEME_INTEGRATION_VERIFICATION.md` and `AI_HANDOFF.md`.

## Workout engine checkpoint — 2026-10-27 (separate Codex branch)

- TRN-03/11/12/13/19: pure nine-metric validation, optional set snapshots, captured latest body weight, independent set-type counting, previous-performance lookup/copy and saved duplicate/fill/reorder/delete commands are implemented on `codex/workout-engine`. UI controls remain coordinated with Claude; these requirements are still partial.
- TRN-30: persisted optional deadlines, ±15-second adjustment, skip, explicit next-set start and measured rest storage are implemented. Screen controls, per-kind defaults, notifications/Live Activity, sound/voice/haptics and locked-device validation remain open. No full timer completion claim.
- Reconcile imported TrainingCore's single-rep convention, invalid-RPE/nonfinite inputs and configurable warm-up PR inclusion with M01/M02 before linking e1RM/PR outputs. This branch does not require another formula decision or activate those estimates.
- Add training and its new fields to protected export/restore and canonical append-only revision storage before any cutover. The legacy 15-model rehearsal remains unchanged. See WORKOUT_ENGINE_HANDOFF.md.

## Custom exercise and menu format — 2026-10-27

- TRN-02: missing exercises can now be created from the live picker, with a prefilled name, and reused in the library. Cancel and duplicate protection are tested. Creation currently uses weight/reps; muscle/equipment/media metadata and the other metric editors remain open.
- FUEL-13: spreadsheet-friendly CSV preparation and the once-per-source metadata format are available in RESTAURANT_MENU_TEMPLATE.md. The existing source-aware importer validates staged output; no real menu dataset was imported and the production flag remains off. Component/modifier imports, permitted current sources and release validation remain open.

## Look-book alignment follow-up (2026-10-28)

- Physical iPhone review: camera feed, keyboard, Face ID, outdoor contrast and
  one-handed use; verify minimum supported iOS separately from current simulator.
- Capture actual Reduce Transparency / Increase Contrast system-mode screens;
  token audits alone do not certify rendered contrast.
- Keep concept-only dose forecasts, provider consensus and e1RM displays out of
  shipped screens until their existing correctness/privacy/licensing gates pass.

## Recording-derived feature review — 2026-10-28 (proposals)

See [RECORDING_FEATURE_REVIEW](RECORDING_FEATURE_REVIEW.md) for 28 functional
opportunities and 12 visual patterns compared to live commit `955a91b`. Priorities
and flags above are unchanged. Suggested sequencing: guided goal setup → shared
food-entry workspace → week strip/manual water → consented Health integration →
progress detail. Adaptive coaching has isolated core functions, not a completed
screen; micronutrients need source/persistence work. Personalization, voice and
other P1 paths remain gated; meal planning remains P2. Social/referral features
are optional proposals. No competitor assets or private recording frames are
imported, and menu-history screenshots do not grant restaurant dataset rights.


## Guided goal setup checkpoint — 2026-10-28

FUEL-20/BODY-07 remain partial. Four-step explicit starting-goal setup, optional
weight target, editable final targets, Profile re-entry and safe local saves are
implemented. No weigh-in is inferred. Existing calorie/rate/BMI guards remain;
clinical eligibility/screening, adaptive coaching, projections, Health and full
portability are still open. Add NutritionGoalSetup to legacy archive/normalized
adapters before live cutover or full export. See GOAL_SETUP_VERIFICATION.


## Pass 2 native visual checkpoint — 2026-10-28

Claude's d956269 is integrated with Codex goal setup and native integration fixes
in 3a5e7bd. Progress hierarchy, shared segments/empty states, Today goal entry and
Settings preview tiles are implemented. 232 native unit checks and 13 distinct
UI scenarios pass across the combined run/focused corrections. This does not
close whole chart/privacy/nutrition requirements. Gemini food entry is pending
its pushed handoff and a final run on its separate simulator. Physical-device,
minimum-iOS, clinical, export/cutover and performance gates remain open.


## Integrated food workspace update — 2026-10-29

Gemini's isolated follow-up 41b3985 is integrated. FUEL-01 convenience now has the
compact capture/library hub, top recents and editable quick review; existing
meal/date/snapshot rules remain. Whole FUEL requirements are still partial.
Claude's new motion/glass package compiles but is not used in real screens.
Before adoption, audit intermediate gradient intensities and actual nested
surfaces, and inspect Reduce Motion/Transparency/Increase Contrast/VoiceOver.
The current deep-glass audit measures peak layers; a shade that improves contrast
can leave its zero-intensity gradient area at the old nested-glass minimum.
Do not treat its peak-only passing result as proof of the entire rendered pane.
No food dataset, Health, clinical, export/cutover or provider gate changes.


## Lookbook V2 session - 2026-10-30

Owner approved full-app design V2, then native iPhone verification, then
adaptive iPad/resizing layouts and AI-assisted beta focused on Frost. See
LOOKBOOK_V2.md and parallel/lookbook-v2/README.md. Initial Diary is rendered;
peer boards, complete responsive/state checks and inspected PDF are pending.
Bounded widget/graphics/fictional-syringe studies are in NEXT_STUDIES.md in that
coordination directory. Logo deferred. No P1/P2 flag, live-calculator or policy
gate is promoted or enabled by these design plans.


## V2 design checkpoint complete - 2026-10-30

Supersedes the initial V2 pending note above: all seven boards, phone reflow and
required states are reviewed with a 15-page PDF and peer handoffs. Native iPhone
translation/testing is next (parallel/v2-native/README.md); iPad/resizing, broad
Frost beta and widget/graphics studies follow. No gated runtime feature is enabled.


## Native V2 remaining design gaps - 2026-10-30

Today's cross-domain timeline, Stack seven-day adherence dots, and Train
last-time/today grid plus steppers remain separate follow-ups. Their V2 boards
are design directions, not new native engines. Keep existing logging, fields
and privacy gates until each data contract and behavior is explicitly tested.
No fake timeline, adherence or inferred health values are shipped by this pass.
Keyboard focus emits an invalid-frame runtime warning on the original a07ceb9
app too; reproducible probe is in docs/evidence/v2-native. Keep as an unresolved
layout diagnostic; no warning-free claim for food workflows.


Claude source-only V2 review 17298c9 (native verification required) also flags
Train's fixed set-grid width on 320pt/large non-AX text and Progress's separate
input/display-unit preference diverging from main settings. Address these in
responsive work and central preference tests, respectively; canonical stored
weights and conversions are not changed by this visual pass. Additional follow-
ups: Skip save-error/undo state and efficient long-range weigh-in text listing.
Do not promote all source-review proposals to native-verified defects.

## Compact-height Diary polish

Full-screen compact-phone landscape captures show that the header/date/library
rows occupy most of the initial viewport. Scrolling and navigation pass, but
content density needs a separate visual pass: reduce redundant spacing while
keeping48pt targets, readable dates and all existing actions. This is a UX
follow-up, not evidence of failed nutrition totals or lost state. Use the
responsive compact Fuel-landscape capture as the reproducible starting point.

## Supplied Gemini restaurant data — 2026-11-01

The 200-chain/1,839-item candidate is inventoried at
`data-intake/restaurants-2026-11-01/README.md`. FUEL-13 remains gated. Fix source
and serving discrepancies, the cross-chain ID collision, rights-review evidence,
field/category mapping and component rules before importing a reviewed subset.
The handoff's chain-population percentage is not full-menu coverage. Prioritize
Chipotle and LongHorn source verification; preserve existing custom-item flows.

## Packaged name search and barcode coverage — 2026-11-01

The 50,000-product bundled barcode catalog is now accessible by product/brand
name, with a reviewed label supplement and CSV research/import contract. Oikos
Pro vanilla source correction is shared by search and barcode. These additions
do not establish broad product coverage. The six-SKU audit has 2 offline hits;
Core Power chocolate 26 g/14 fl oz, Coca-Cola 2 L, Barilla spaghetti 16 oz and Jif
creamy 16 oz are queued for source-backed collection. Expand using enumerated
brand/SKU batches, retain source versions, and scale beyond the 1,000-row label
supplement in the public catalog build pipeline. Physical iPhone optical scanning,
glare/focus/curved labels and minimum-iOS execution remain open. UPC-E camera
normalization is tested separately from camera optics. Live provider setup stays
pending; no coverage percentage beyond the stated convenience sample is claimed.

## Cards/widgets peer review follow-ups (2026-11-01)

- Fixed on codex/progress-unit-consistency (see PROGRESS_UNIT_CONSISTENCY.md): Progress weight-unit divergence: entry form's legacy
  AppStorage versus runtime.settings.massUnit; consolidate without stored-value
  conversion. Claude's top finding; migration and native cross-screen/relaunch/cancel regression checks pass.
- Audit Diary/search/copy energy labels against the kJ setting. Display-only
  consistency; do not change canonical kcal or label-source values.
- Reproduce Stack Skip save-error/undo behavior before fixing. Compound-name
  concealment on Today is a separate privacy preference suggestion, not a new
  blocker or permission request in this batch.
- Gemini's Frost chrome/disabled-style proposals need current captures and
  measured contrast; static lint does not establish layout/contrast compliance.
  Do not adopt tertiary text as a contrast improvement without measurement.
  Existing keyboard warning and virtualized audit limitations remain distinct
  from app correctness defects; do not patch speculative geometry.
- Native small/medium widget gallery, real redaction/locked-device refresh and
  real Health permissions/data/source overlap need physical QA. No “live” or
  broad-device claim until that evidence exists. Add workout/progress cards and
  widget families in later bounded passes after nutrition behavior is reviewed.
