# How Caliber calculates

## Dinner comparisons and cooked recipe batches

Each Dinner Swap option adds one reviewed portion to the existing selected
date's diary totals. Today's goal uses the existing Profile values and
optional Health energy adjustment. A planned portion enters the diary when
the user confirms the dinner.

Cooked batch nutrition is frozen from the complete saved recipe at batch
creation. The amount logged divided by the measured cooked yield or explicit
portion count determines its share of the batch nutrition. Remaining quantity
is the starting amount minus the diary's linked quantities, the shared amount
and the discarded amount. A diary quantity edit changes how much was eaten.
Personal barcode labels use the confirmed per-serving values and grams only
when explicitly supplied.

## Portion preview, lift comparison and day plans

The portion preview takes the saved food totals for the selected date, adds the
portion under review, and subtracts each resulting total from its saved goal.
A positive excess appears as above goal. Reported food energy stays separate
from the 4/4/9 calculation used by Macro Mix. Today's energy comparison uses
the existing optional Apple Health adjustment.

Lift comparisons display completed working sets of the same exercise and gym.
They match food by the local calendar date on which each workout started.
Daily food totals include the portions recorded in the diary. They describe
what was saved across the whole date. Missing diary data is called out.

A day plan shows the numbers explicitly saved for that date alongside diary
totals and whether a completed workout with sets was logged for the date.
Reusing or changing a template affects the new date you save. Day plans are
separate from the main calorie goal, Macro Mix, streaks and widget targets.

Draft explanation · 2026-10-07. The first section describes the current code inspected in Phase 0. Later sections are a **future specification**, not features or medical claims already shipped. Calculations help explain logged information; they do not determine treatment, a suitable dose or an individually safe intake.

## What the current app calculates

**Food totals:** multiply the calories, protein, carbohydrate and fat for one serving by the logged quantity, then add the entries for the day/meal. A supported double ingredient contributes twice its base values. User edits belong to the saved food snapshot, so changing a restaurant menu should not change yesterday's diary.

Calories and macros are independently editable. The app preserves the entered or source-provided calories instead of forcing them to equal a macro estimate. Serving basis and source matter: an estimated photo match or restaurant portion is not a laboratory measurement of the meal actually eaten.

**Weight units:** one pound equals 0.45359237 kilograms; conversion multiplies or divides by that factor. Current `WeightEntry` storage is in pounds. Future canonical-kilogram migration must preserve the original entered number/unit and existing records.

**Energy display units:** nutrition values, goals and diary arithmetic remain stored in kilocalories (kcal). When the saved display preference is kilojoules (kJ), the app converts each final figure as `kJ = kcal × 4.184`, using the existing `UnitFormatting.energy` helper. It sums and compares kcal first, then converts the result once. kJ display uses at most one decimal place; rows are never added from already-rounded figures. Food-entry editors, label/source facts and the confirmed Apple Health activity allowance remain kcal. A positive over-goal amount that would round to `0 kJ` is shown as `<0.1 kJ`, so the display does not claim zero while the raw amount is positive. No stored value or calorie-goal formula changes.

**Current progress summary:** the latest positive finite reading, the change from the first to last reading, and the smoothed weight trend below. Progress shows the trend's latest value as "Trend weight" and its change across the selected range; the dots are the raw readings. The trend uses `NutritionCore.WeightTrend` (α = 0.1, one mean reading per local day) over every saved weigh-in, so a short range does not restart it. `WeightProgressSummary` does **not** implement an expenditure estimate or projected date. `NutritionInput` rejects negative/non-finite macro values and nonpositive quantities. These code observations are not a new execution or audit of all app paths.

**Macro Mix Score:** Caliber converts the protein, carbs and fat logged for the selected day and the three saved macro goals into energy shares. Protein and carbs count as 4 kcal per gram and fat as 9. Caliber subtracts half the sum of the absolute differences between logged and goal shares from 1, then multiplies by 100 and rounds to the nearest whole number. A matching split scores 100 at any quantity. For example, 40 g protein, 60 g carbs and 20 g fat score 100 against 120 g, 180 g and 60 g goals, with two thirds of each goal left.

**Macro projection:** Today scales the logged mix to the combined energy implied by the three macro goals. This assumes you keep the same mix and reach that combined energy. Caliber starts projecting at 25% of the combined amount. It calls the projection on track when all three amounts land within 10% of their respective goals, including the endpoints. If a macro is already more than 10% above goal, or the combined amount is already reached, Today shows recorded values. Diary shows recorded progress for other dates and compares it with current goals. The score and projection need positive finite goals for all three macros and usable logged macros. Individual bars can show the logged amount or a balance against each available goal.

## Today nutrition streaks

The strip shows seven local dates ending today and highlights today. When
streaks are enabled, a checkmark indicates that the logged grams of
protein, carbs and fat each fall between 90% and 110% of their saved goals,
including the endpoints. Each portion contributes its saved grams multiplied by
the logged quantity. A logged day with unusable data cannot qualify for macro
goals. Today’s marker updates from saved entries and reflects the day so far.

The macro goal streak counts consecutive completed dates ending yesterday.
Past dates are compared with current goals, so a goal change can change the
count. All three goals must be positive. The independent logging streak counts
consecutive local dates with at least one usable food entry. It starts from
today when there is a log and from yesterday otherwise. A gap breaks the run.

Streak counters and goal markers require opt-in. They pause when the saved
calorie goal is below the applicable Caliber floor or when both of the last
two completed days have usable logs totaling below that floor. The saved
equation form determines the floor when available. Otherwise the pause uses
Caliber’s lower floor. An empty day or partial today does not indicate low
intake. Number-free mode hides the header and counters.

## Weekly nutrition overview — 2026-11-18

Progress shows seven local calendar dates ending today. Each bar sums saved diary
entries for that date, including serving quantities, through the current time;
future-dated entries are excluded. The displayed logged-day average divides the
sum by the number of days with entries, including an explicitly logged zero and
partial today. Days with no entries have dashed empty tracks and are excluded
from that average. This is recorded intake, not an estimate of missing meals.
Each metric has its own zero-based scale, labeled with its upper bound; bar
heights across different nutrients are not directly comparable. Energy uses the
saved kcal/kJ display preference. The current calorie goal is labeled separately
and does not change recorded values or the bar scale. The existing macro energy
split and weight trend remain separate views.

## Packaged-food source units — November 19, 2026

The USDA importer maps GRM to grams and MLT to millilitres, the meanings given
by GS1 T0055. Values are not multiplied during that normalization. Nutrients
retain the source 100 g or 100 mL basis; a declared 56 g serving with 357 kcal
per 100 g remains `357 × 56 / 100 = 199.92 kcal`. Unknown or contradictory units
remain excluded, and millilitres do not become grams. Missing nutrients never
become zero. A reviewed exact-product label can supersede an older public label;
this does not recalculate existing personal diary snapshots.

## Future calculation principles

Every estimate must show its method, source/version, input coverage and limitations. Missing is different from zero. A value users correct remains their value, with provenance retained. Display rounding must not silently alter stored amounts.

Day/week totals will use the recorded local date, IANA time zone and chosen week start; they will not regroup historical entries at UTC midnight. Exact events retain UTC timestamps for elapsed-time calculations. Aggregated series state whether they sum, average, select last or select maximum, and keep gaps visible.

The future pure Swift core takes typed values rather than UI or database models. Dose mass, volume, biological activity and device markings are separate dimensions; dose calculations use integers or fixed-point decimals, never binary floating-point. The current `Double` nutrition helpers are not a dosing engine.

## Training estimates — planned

For load `w` and repetitions `r`:

| Method | Formula | Arithmetic example, 100 kg × 5 |
| --- | --- | --- |
| Epley | `w × (1 + r/30)` | 116.6667 kg, displayed 116.67 |
| Brzycki | `36w / (37 − r)` | 112.5 kg |
| O'Conner | `w × (1 + 0.025r)` | 112.5 kg |
| Lombardi | `w × r^0.10` | 117.4619 kg, displayed 117.46 |

These are estimated one-repetition maxima, not instructions to attempt that load. The brief proposes low confidence above 12 repetitions and default exclusion from e1RM records. RPE adjustment uses effective repetitions `r + RIR`, with `RIR = 10 − RPE`; unlogged effort must not be invented. Mayhew, Wathan and Lander await pinned original formulas and domain rules before implementation.

Volume adds `load × repetitions` for counted sets. Warm-ups are excluded by default. Weighted bodyweight uses bodyweight plus added load; assisted uses bodyweight minus assistance. Dumbbell load is per hand unless “count both hands” is enabled. Muscle attribution defaults to 1.0 for primary muscles and 0.5 for secondary muscles; these are accounting weights, not a measurement of biological stimulus. Hard-set filtering uses RIR ≤4 or unlogged RIR under the brief's convention.

Rep records mean **at least N repetitions**: a heavier set improves every eligible N ≤ its repetitions. Edits/deletions recompute history; a tie does not create a heavier record.

## Nutrition and body estimates — planned

| Calculation | Proposed method | Meaning / limit |
| --- | --- | --- |
| Resting energy | Mifflin–St Jeor: `10 × kg + 6.25 × cm − 5 × age + coefficient`; coefficient +5 or −161 under the published sex-specific forms. Katch–McArdle: `370 + 21.6 × lean mass kg`. | Population estimates; sex-input handling, eligibility and clinical review remain unresolved. Do not infer the coefficient from gender identity or appearance. |
| Activity estimate | Resting estimate × one selected factor: 1.2, 1.375, 1.55, 1.725 or 1.9. | Approximate starting estimate; do not double-count exercise/Health activity. |
| Weight trend | First reading seeds trend; each update uses `previous + gain × (reading − previous)`. α =0.1; over n elapsed calendar days, gain `1 − 0.9^n`. | Smooths variation but cannot explain its cause. Daily reading selection still needs a rule. |
| Expenditure | `mean intake − (change in trend kg × 7,700 / elapsed days)`. Proposed window 14–21 days and ≥70% logged-day coverage. | Negative weight change raises this arithmetic estimate. Missing intake is not zero. 7,700 is a modeling approximation, not a promise of a particular weight change. |
| Target changes | Proposed maximum change of ±150 kcal per weekly update. | A stability constraint, not proof of appropriate intake. Confidence/complete-day definitions remain to be specified. |
| Energy cross-check | `4 × protein g + 4 × carbohydrate g + 9 × fat g + 7 × alcohol g`. | A review flag, not an automatic correction of label calories. Fiber, polyols and label rounding can differ; the >10% comparison denominator is not yet specified. |

Weight-loss projections must be unavailable when evidence is insufficient or the observed direction does not approach the goal. Avoid exact-date promises. Brief calorie floors, BMI and rate caps are provisional product rules awaiting clinical review; none establishes a universal safe intake or diagnosis. Hide-numbers mode must cover charts, summaries and shared surfaces too.

### Local starting target implementation — 2026-10-24

The Profile screen now implements the Mifflin–St Jeor starting estimate above. The user explicitly selects the `+5` or `−161` published equation form; Caliber does not infer it from a name, appearance, or gender identity. Maintenance is resting energy multiplied by exactly one selected activity factor. Cut/bulk adjustments use the requested percentage of current body weight and the brief's `7,700 kcal/kg ÷ 7 days` arithmetic. This is a simple starting estimate, not the later adaptive expenditure engine or a promise of weight change.

For the default balanced starting macros, protein is `2.2 g/kg` for a cut and `2.0 g/kg` otherwise. Fat is the larger of `0.6 g/kg` and `20% of target energy ÷ 9`; carbohydrates receive the remaining energy at `4 kcal/g`; fiber is `14 g per 1,000 kcal`. A negative carbohydrate remainder fails instead of producing an impossible target. Every saved manual calorie goal must also meet the selected form's product floor.

The pure engine blocks cut targets below BMI 18.5, rejects a weekly loss rate above 1% of body weight, and raises a calculated target to the product floor of 1,200 or 1,500 kcal for the selected equation form. There is no clinician-override flow yet. Pregnancy, breastfeeding, eating-disorder risk screening, Katch–McArdle, adaptive estimates, step-informed activity, and clinical suitability review remain release gates for full FUEL-20/BODY-07 completion.

## Stack arithmetic — calculator gated; logging slice implemented 2026-10-26

No dose is chosen, recommended, rounded into a recommendation or generated by AI. Any calculator depends on the eligibility review in [COMPLIANCE](COMPLIANCE.md). These anonymous numbers are **test fixtures, not instructions for preparing or taking a substance**.

For a mass-only mathematical fixture, concentration is mass divided by **final solution volume**; draw volume is user-supplied target mass divided by concentration. U-100 and U-40 markings correspond to 100 and 40 markings per mL respectively. Syringe markings are not biological international units. The brief's use of “diluent volume” assumes it equals final volume; actual product instructions must resolve that assumption before a product-specific calculation.

| Synthetic input | Expected arithmetic |
| --- | --- |
| 5 mg / 2 mL; input amount 0.25 mg | 2.5 mg/mL; 0.10 mL; 10 U-100 markings; 20 full amounts |
| 10 mg / 1 mL; input amount 2.5 mg | 10 mg/mL; 0.25 mL; 25 markings; 4 full amounts |
| 2 mg / 2 mL; input amount 0.3 mg | 1 mg/mL; 0.30 mL; 30 markings; 6 full amounts, 0.2 mg theoretical remainder before waste |
| 10 mg total, equal mass components / 2 mL; input draw 0.10 mL | 250 µg of each component |

IU denotes biological activity, not mass. An IU-based amount may only be calculated in a compatible IU concentration; conversion to mg/µg requires an authoritative product-specific potency and a reviewed use case. Pen clicks require that exact product's verified amount-per-click. No universal click conversion, generic “units” field or cross-route assumption is acceptable.

Capacity and unit mismatches block calculation. The proposed <2-mark warning does not imply that larger draws are accurate or safe. Waste/priming and beyond-use dates must come from user/label information, never invented defaults. “Pick a diluent” reverse recommendations remain disabled pending clinical/policy review; the app must not choose formulation instructions.

**Illustrative active amount:** with positive known half-life H, elimination rate `ke = ln(2)/H`. A past logged amount D contributes `D × 0.5^(elapsed/H)` in the instant-absorption model. Future events contribute nothing. If a reviewed absorption model is enabled, use `D × ka/(ka−ke) × (exp(−ke×t) − exp(−ka×t))`, with limit `D × ke × t × exp(−ke×t)` when rates coincide. Rates and elapsed time must use matching units. Unknown/nonpositive half-life disables the curve. This simplified modeled amount is **not blood concentration**, bioavailability, treatment effectiveness, interaction advice or safe timing. Separate compounds are not summed as interchangeable amounts. No clinical targets or next-dose advice follow from the chart.

**Implemented logging slice (D111).** Schedules, dose states (due within 12 h, then missed; on time within 60 min) and the double-dose check (a dose within max(1 h, 25% of the expected interval) of the last one asks first) use `StackCore`. Supply left = doses in the current supply − doses taken since its start date. The illustrative estimate uses only the instant-absorption formula above, from a half-life the person entered with its source, and is off unless `feature.stk-10` is on. Amounts are stored as exact decimal strings; units are never converted. No calculator is shown.

## Associations and trends — planned

Spearman correlation compares ranks of paired observations; report the paired count, dates, coverage, lag and 95% bootstrap interval. Fewer than 14 pairs is insufficient under the brief. Constant series are undefined, not zero correlation. Even a strong association is not causation or a reason to change treatment. Searching many pairs/lags raises false-positive risk.

Theil–Sen slopes and detrended median absolute deviation (MAD) support descriptive trend gates. Compare **change over a defined span** with noise in matching units, not a per-day slope directly with a value-unit MAD. Inputs, methods and thresholds are stored for the “Why?” explanation. AI may rephrase these facts but cannot invent them.

## Specification decisions and review gates

The explicit §9 numeric goldens are arithmetically consistent. This does not validate the clinical models. Proposed engineering defaults for M01–M11 are now recorded in [DECISIONS](DECISIONS.md). The table below records the original ambiguity; clinical, reference-source and statistical review gates remain open before released engines.

| ID | Missing or ambiguous rule |
| --- | --- |
| M01 | Allowed rep/RPE/RIR domains; 1-rep convention; Brzycki's r=37 singularity; observed versus effective reps for confidence gate; exact Mayhew/Wathan/Lander sources. |
| M02 | Assisted-load floor, unilateral/count-both behavior, edited bodyweight source, interaction of fractional/hard-set filters; rep-record category limits. |
| M03 | Same-day weigh-in aggregation and duplicate order; elapsed-day count across local-date gaps; EWMA recomputation after edit/delete. |
| M04 | Complete intake day, coverage denominator, missingness bias, window endpoints, minimum paired weights, confidence method and timing of weekly clamp. |
| M05 | Sex-specific energy coefficient eligibility, missing body-fat method, “0.6 g/kg or 20%” fat-floor interpretation, negative remaining carbs and target override policy. |
| M06 | Energy mismatch denominator/zero handling; fiber/polyol/alcohol treatment; units and portion basis in imported nutrition. |
| M07 | Final versus added volume; fixed-point scale/overflow; supported instrument increments, intermediate/display rounding, retained remainder and supplied waste. |
| M08 | Product potency/click factors, source validation/expiry, incompatible blends, days-of-supply treatment for PRN/variable schedules. |
| M09 | Absorption lag versus ka, tolerance for nearly equal rates, half-life source validity and permitted modeling use. Accumulation `1/(1−0.5^(interval/H))` requires positive interval/H and must not become scheduling advice. |
| M10 | Spearman ties, lag direction, paired-day alignment, bootstrap type/seed/autocorrelation, multiple-comparison presentation and minimum time span. |
| M11 | Theil–Sen duplicate timestamps, MAD scaling and change horizon; threshold behavior for zero noise, outliers and insufficient data. |
| M12 | Official coefficient editions, categories/units and licensed worked examples for DOTS/IPF GL/Wilks/Sinclair; source and review dates for every reference estimate. |

Named future formulas here reproduce the owner's specification. Original publication/reference selection and clinical suitability have **not** been fully validated in Phase 0. Approved method/source versions must replace these pending entries before publishing the corresponding user feature. See [TEST_PLAN](TEST_PLAN.md).

## Foundation charts and conversions — implemented 2026-10-08

The demo contains fictional observations and never estimates the user's food, training or dose. Its simulation levels are arbitrary units with no compound, regimen or clinical interpretation.

Chart ranges use the dataset's local calendar: the last week, month, three months or year, ending on the latest observation day. Missing days stay missing and break the line. Coverage counts distinct days with a finite observation divided by the displayed calendar-day count; multiple observations on a day do not increase coverage. A measured zero is valid. Tables show unlogged days explicitly. First-to-last change is the final valid observation minus the first valid observation in the window; it is descriptive, not a smoothed trend, causal explanation or forecast. The padded vertical scale is labeled and may exclude zero to make changes readable. No clinical confidence interval is implied.

New unit helpers use 1 lb = 0.45359237 kg, 1 inch = 2.54 cm, 1 kcal = 4.184 kJ and 1 US fl oz = 29.5735295625 mL; °F = °C × 9/5 + 32. Original entered text and unit are preserved separately. Grouping/partial numeric strings, negative mass and nonfinite values are rejected by the new strict parser. Existing food/Progress input adapters retain their prior behavior until their focused locale audit is completed.

The Progress graph draws raw readings as dots and the §9.3 EWMA trend as a line. Foundation does not yet use the expenditure, strength or dose engines in §9.3. Demo training volume is synthetic seeded data, not a verified live Train calculation.


## Editable decimal inputs

Use the decimal separator selected in Settings. We accept a complete nonnegative decimal, trim surrounding spaces, and reject grouping separators, partial parses, scientific notation, infinity and NaN. Serving quantities and logged weight must be greater than zero. Switching display formats replaces only the separator; it does not change or round stored nutrition or weight. Existing nutrition drafts preserve the full finite value, including very small quantities. These parsing rules are input validation, not a nutrition estimate.

## Offline foods and barcode portions — implemented 2026-10-14

USDA Foundation values describe **100 grams of the food in the preparation named**. Select raw/cooked/ripe versions carefully. For a selected mass, multiply each source nutrient by `entered grams / 100`. Keep full precision when saving; round only display text. USDA energy uses the available specific Atwater value first, general Atwater second, then reported kcal. Calories are not replaced with `4P + 4C + 9F`. Missing/negative/nonfinite nutrients and wrong units are excluded from this small catalog, never filled with zero. A published zero is retained. The bundled 311 foods are not all of FoodData Central.

A barcode product uses a complete explicit label basis: for example 30 g, 100 g, 100 ml or a stated serving. For an explicit mass basis, `portion nutrient = basis nutrient × entered grams / basis grams`. For volume/serving without gram mass, use a number-of-portions multiplier; never assume ml weighs the same as g. Current Open Food Facts `carbohydrates-total` is required for total carbs; its net carbohydrate field is not a substitute. Ambiguous, prepared, estimated or incomplete records produce a fallback message.

Editing macros replaces the values **for the selected portion**, then the number-of-portions multiplier applies once. A new personal food and immutable diary snapshot are saved; the reference catalog is unchanged. Changing the gram amount resets a pending override so values are not accidentally carried to a different portion. Invalid/nonpositive mass/quantity and nonfinite/overflowing totals are rejected. Barcode check digits establish code integrity, not nutrition accuracy; users still compare the returned label values and serving.

The normalized migration rehearsal preserves original diary snapshots and serving values as typed data when serving grams are unknown. It does not convert arbitrary servings to per-100g nutrients. Original lb values and timestamps stay available; kg uses 0.45359237 and local dates use the explicitly recorded timezone assumption. No new weight trend or calorie-target estimate is introduced.

## Recent foods, favorites and repeat logging — implemented 2026-10-14

Recent foods are ordered by their latest logged timestamp. Frequently logged foods are ordered by the number of distinct diary entries, with latest use and a stable identity as tie-breakers. Quantity is **not** a frequency score: a log of 2 portions counts as one log. Future calendar days, invalid nutrition and missing foods are excluded. The newest valid logged quantity is the default when opening a repeat review. The index uses the current selected calendar's end-of-today boundary; it is not a nutrition trend or an estimate of adherence.

An exact content key groups food copies with the same name, serving description, source, nutrition and menu identity. It deliberately keeps raw/cooked variants and edited nutrition apart. Favorite keys are stored locally; their source foods or saved personal copies provide the displayed nutrition. Favoriting a personal food saves it to My Foods; removing the star does not delete the food or earlier logs.

For weight ounces, `grams = ounces × 28.349523125`. For a source portion with known mass, `grams = count × source portion grams`. The review then uses the same source-to-grams nutrient scaling as before, once. Changing display units keeps the exact selected mass and any macro override; typing a different amount resets the override. No rounding is introduced into the saved calculation. Without source mass, only the original serving multiplier is available; fluid ounces, cups, tablespoons, density and cooked-yield conversions are not invented.

Copying a meal/day freezes each selected food's per-serving nutrition, quantity, serving/source details and note, then creates a new independent log at the chosen destination date. A selected destination meal replaces the meal slot; otherwise each original meal is retained. Copy preview and save use identical validation/totals. Missing/invalid selected foods block copying until excluded or corrected. Aggregate overflow is rejected. Previous day means the calendar's previous day, which can span 23 or 25 hours at DST changes, not a fixed subtraction of 86,400 seconds. Repeating a food through its ordinary review reuses nutrition/quantity; copying a meal/day also preserves its entry notes.

## Source-defined household measures — implemented 2026-10-14

The expanded catalog contains 311 Foundation foods from April 2026 and 7,793 SR Legacy foods from April 2018. Each nutrient still uses 100 g of the named preparation. The older SR data remains explicitly labeled historical; it is not a current package label or restaurant menu.

Only a source-supplied gram weight makes a household measure available. `selected grams = number of measures × source gramWeight`; then `nutrient = source nutrient per 100 g × selected grams / 100`. USDA's `amount` is already part of the displayed measure label, so it is not multiplied into gramWeight again. Example from the pinned rice record FDC168878: 1 cup = 158 g; 2 cups = 316 g and 130 × 3.16 = 410.8 kcal. FDC172470's 2 tbsp serving weighs 32 g, so one such measure is 32 g, not 64 g. Full numeric precision is retained, with display formatting only.

Changing the unit/measure keeps the same food mass and any personal macro edit; the count is converted. Enter 1 to choose one complete displayed measure. Typing a new number resets a pending macro edit. Saving records the resolved grams and, when a household measure is selected, its entered count/label in the existing serving text. No ml-to-g, unlisted household measure or raw-to-cooked yield is inferred.

Search requires every normalized word prefix, gives exact words/phrases higher relevance, and prefers Foundation for relevance ties before stable name/ID ordering. Accented text and punctuation are normalized for search only; displayed preparation names remain unchanged. This source preference is a search rule, not a personal health estimate or guarantee that a food matches a user's label.

## Packaged label bases — implemented 2026-10-15

USDA Branded values use 100 g **or 100 mL**, based on the explicit provider serving unit. [USDA's documentation](https://fdc.nal.usda.gov/GBFPD_Documentation/) describes this standardization and explains that missing nutrients are not zeros. A source serving scales each reported nutrient by `source serving quantity / 100`. A mass serving supplies its stated gram basis; a liquid serving remains a volume portion with no gram conversion. Number-of-portions then multiplies that source serving once. Reported kcal are retained rather than recomputed from rounded macros.

Pinned-record checks: FDC 2212186 reports 393 kcal/100 g and a 28 g serving, producing 110.04 kcal; 56 g gives 220.08 kcal. FDC 2475195 reports 44 kcal/100 mL and a 250 mL serving, producing 110 kcal; two source servings give 220 kcal with no inferred 500 g. These verify source math, not present-day package labels. Personal overrides apply to the reviewed source portion before its count multiplier.

Barcode identity uses checksum-valid canonical GTIN14 text, preserving leading zeros and UPC/EAN equivalence. The source pipeline excludes reserved all-zero values and ambiguous latest versions; a checksum does not prove assignment or label correctness. Current-package comparison remains necessary. Missing local products can be entered manually; only an explicitly configured/permitted remote provider can receive a lookup.

## Restaurant import servings — prepared 2026-10-15

Every imported number describes the complete servingDescription supplied by the permitted source. A known servingGrams value permits `nutrition × selected grams / servingGrams`; unknown mass permits only a count of the stated portion. No density, household mass, cooked yield, side inclusion or recipe modifier is guessed. Source kcal are preserved rather than reconstructed from rounded macros. Personal overrides replace values for the reviewed portion, then any portion count applies once. This importer adds no nutrition estimate and currently ships with zero real imported menu items.

## Recipe and reusable-meal portions — implemented 2026-10-24

Each ingredient begins with complete nutrients for its displayed source portion
(for example, one saved-food serving or 100 g from the USDA catalog). The user
enters how many of those portions go into the batch. For each nutrient,
`batch total = sum(source portion nutrient × ingredient quantity)`. The app keeps
reported calories as supplied; it does not reconstruct calories from rounded
protein, carbohydrate, and fat.

`per-serving nutrient = batch total / entered batch servings`. When the user has
measured the cooked batch weight, `cooked-gram nutrient = batch total × selected
cooked grams / measured cooked batch grams`. A raw-to-cooked yield ratio appears
only if both measured values are entered: `measured cooked grams / measured raw
grams`. This ratio describes measured weight change only. It does not change
nutrition, estimate water loss or nutrient retention, or convert ingredient
weights between raw and cooked states. No density or unmeasured serving weight is
assumed. The user can instead enter a manual ingredient with explicit portion
macros, including a current package label. Every logged serving is a personal
snapshot; a personal macro override replaces the portion values for that diary
entry only.

## Theme integration — 2026-10-25

Graphite/Frost changes presentation only. Today and Diary still use the same `MacroCalculator` totals; weight charts still display recorded readings. No goal, portion, nutrient, workout-volume, or weight calculation changed. Color and placement never change a saved value.

## Photo estimates (FUEL-10, preview)

A meal photo's foods and gram weights are **estimates proposed by a vision model** (`claude-opus-5-5`, prompt `food-photo-v1`), shown with its confidence. The model supplies no calories or macros. Each item is matched to a USDA food and opened in the normal review with the proposed grams, where the person can change the food or the weight; energy and macros are the database's per-100 g values times the confirmed grams, as for any USDA food. Nothing is logged without that confirmation. Accuracy has not been measured yet: the brief's food-photo eval (≥200 meals, median and P90 absolute % error for kcal and protein) is still to be built.

## Nutrition labels (FUEL-11) and typed lists (FUEL-12)

A label photo is read on the device; `LabelParser` cross-checks each amount with its % Daily Value and flags a calorie total that disagrees with 4P + 4C + 9F beyond label rounding. Values that were not read stay empty. In a typed list ("2 eggs, a banana"), an amount becomes a portion only as grams, ounces or one of the source's listed servings; otherwise the person chooses.

## Workout input and rest foundation — 2026-10-27

On the separate workout-engine branch, each new completed set captures its measurement type. Weight × reps uses entered load × reps; bodyweight uses captured BW × reps; weighted BW uses (BW + added) × reps; assisted BW uses (BW − assistance) × reps and rejects assistance above BW. Latest valid weigh-in at/before the set time is captured, with its source ID/date. Editing that weigh-in later does not rewrite old sets. Explicit set edits can supply a replacement reading. Duration, weight × duration, distance and distance × duration contribute no rep tonnage. Reps-only sets have no known load. A side label alone never doubles the total. Legacy completed sets retain their original weight × reps until explicitly edited.

Entered load/distance values and units are retained independently from canonical kg/meters. One mile is 1,609.344 m; one yard is 0.9144 m. Duration is positive seconds. Weight can be zero; duration, distance and integer repetitions must be positive. Exactly one effort scale is captured: RPE 0–10 or nonnegative RIR. Hard-set eligibility uses RIR ≤4, or 10−RPE ≤4, or unknown effort under the brief's convention. Warm-up volume/hard-set/PR defaults are excluded; volume and hard-set overrides are separate choices. Warm-ups never become PR-eligible. No new e1RM result is exposed.

A rest countdown is a saved target deadline minus current time, floored at zero. A process restart does not reset that deadline. The optional target comes from an explicit set/exercise choice; no training recommendation is inferred. Actual rest is elapsed time from the previous set's completion to an explicit next-set start. Target expiry, skipping and the next completion do not establish actual rest; unmeasured rest stays unknown. Copies clear observed effort, captured BW and measured rest for the new session. Screen controls and system alert delivery are separate integration work.

## Restaurant spreadsheet input — 2026-10-27

CSV meal rows describe one explicit source serving. Calories and protein/total-carbohydrate/fat grams are copied as given and never calculated from the name, photo or each other. Blank nutrient cells fail instead of becoming zero. Blank serving grams remain unknown and cannot enable gram-based logging. Categories only organize rows; an entrée and side are not automatically summed or assumed included. Existing reviewed serving multiplication and personal macro overrides continue unchanged.

## Look-book presentation alignment (2026-10-28)

No health calculation changes. Weight dots remain saved weigh-ins; the trend uses
the existing history and smoothing factor 0.1. Its explanation is available from
the chart's information button. Weight display keeps up to two decimal places.
Seven-day calories, the target rule and macro energy shares keep their existing
methods; smaller chart heights only affect layout. Workout Previous uses the
existing tested history service and converts canonical kilograms into the current
mass unit before formatting. No new dose forecasts, nutrition estimates or e1RM
values were introduced for visual similarity.


## Guided starting-goal setup — 2026-10-28

The four-step setup reuses the existing starting-target engine above; no energy
formula changes. Equation form is explicit, adult age is entered without a birth
date, and activity is applied once. Daily calorie/macro edits are saved only on
confirmation. All values must be finite/nonnegative; calories retain the engine's
selected-form floor. Macro energy must be finite but need not equal entered kcal.
These product guards do not establish clinical suitability or a universal safe
intake. Existing clinical screening/release gates remain.

A new optional cut target must be below the entered reference weight and at/above
BMI 18.5; gain targets must be higher. The reference is retained when reopening
an unchanged target so achieving it does not invalidate daily-goal edits. A new
goal clears the old target. This is target metadata, not a forecast or a weigh-in.
No finish date or adaptive recommendation is shown. Canonical measurement caches
prevent repeated unit-conversion drift; editable locale numbers have no grouping
or scientific notation and retain precision independently from display rounding.


## Food-entry workspace integration — 2026-10-29

The hub does not change source nutrition arithmetic. A recent item's last-used
quantity pre-fills its editable review and is applied once on confirmation.
Manual entry requires all four explicit finite nonnegative nutrition values;
blank protein/carbohydrate/fat is unknown and cannot silently become zero.
Displayed totals are entered per-serving values times the confirmed quantity.
Cancellation writes nothing; personal edits create independent diary snapshots.
Past/today/future labels compare calendar day starts and preserve selected meal
and timestamp. No weight, calorie or dose calculation comes from a visual effect.

## Diary V2 progress display - 2026-10-30

The diary still adds independently recorded calorie and macro values from food
snapshots. Its new energy ring divides reported calories by an explicitly saved
positive calorie goal; it does not rebuild calories from protein/carbs/fat or
subtract activity. The ring stops at full visually. The text keeps actual totals
and shows either `goal - logged` remaining or `logged - goal` above goal, with
zero at equality. No target is changed by this comparison. In this existing
diary screen, calories mean dietary kilocalories; the saved amounts are unchanged.

Missing, nonpositive or non-finite goals have no progress/remaining estimate.
Invalid recorded values display unavailable rather than plausible zero intake.
These checks and visual clamping are presentation only, not an intake or target
recommendation. Macros use their own saved gram targets under the same display
rules. Date arrows move one calendar day, using the same calendar as diary
filtering; they never add a fixed 86,400-second offset or move recorded entries.


Today's left/over comparison still uses actual reported energy and the explicitly
saved goal in the selected display unit. A positive overage below one display
unit reads “less than one unit over” rather than “zero over”. The exact diary total and
target are unchanged; this bound is display formatting, not a target adjustment.
The native fixture check verifies 2,350.25 recorded kcal against a 2,350 kcal goal,
with the exact diary total preserved.

## Responsive V2 display note — 2026-10-31

Screen width selects the layout only. It never changes serving quantity,
nutrition totals, targets, workout units or saved values. Native QA uses
fictional records to check that fractional input survives rotation and that a
food is added once. Width bounds do not introduce a new health estimate.

## Reviewed packaged-label servings — November 2026

Each imported label states calories, protein, total carbohydrate and fat for ONE
explicit serving. Preserve reported calories instead of recreating them with
4/4/9. If a source states 150 g and 130 calories, that portion is 130 calories
and 300 g is 260 calories. Volume can multiply portions but cannot supply grams.
Unknown mass stays unknown. Exact GTIN corrections use reviewed source facts for
future reviews only; old saved logs do not change. This adapts a source to the
existing portion math rather than introducing a new health formula.

## Optional Apple Health calorie adjustment

This estimate uses a daily Active Energy allowance the person enters and confirms
as already included in their base goal. The activity label alone cannot determine
that allowance. Review it whenever changing the base goal or activity setting.

`adjustment = max(0, today's readable Health Active Energy kcal - confirmed allowance kcal)`

`today's displayed goal = saved base calorie goal + adjustment`

Example: base 2,000, Active Energy 450 and allowance 300 gives a 150 adjustment and
2,150 displayed goal. At 200 active calories the goal remains 2,000; the feature
does not reduce the base goal. Re-reading 450 replaces the observation rather
than adding a second credit. Recorded intake and protein/carbs/fat goals never
change. No macro-derived calories, resting-energy addition, workout double
addition, inferred deficits or future-day projections occur.

Reading and adjustment are off by default. No confirmed allowance, missing data,
invalid numbers, clock reversal, timezone/day mismatch, arithmetic overflow or
an observation at least 15 minutes old yields no credit. Absence is not a reported
zero and cannot prove read permission was denied. Previous days use their base
presentation; no historical Health credits are persisted. Health and device
energy values are estimates with possible lag and incomplete coverage, not exact
measurements or intake prescriptions. The app refreshes when active/returned or
manually requested, not continuously in the background.

Reference APIs: Apple's [Active Energy type](https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/activeenergyburned),
[statistical queries](https://developer.apple.com/documentation/healthkit/executing-statistical-queries)
and [read authorization privacy](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data).

## Seasonal appearance date rule

This is presentation, not a health estimate. Christmas appears when the current
Gregorian month is December in the iPhone's current timezone. It begins at local
midnight December 1 and ends at local midnight January 1, every year. Calendar
midnight scheduling handles DST without assuming every day is 24 hours. Invalid
dates keep the normal appearance. Returning to the app or changing system time/
timezone rechecks the rule. The device clock is the authority; this does not claim
server time, account eligibility or protection against manually changing that
clock. Saved theme preferences and all nutrition/body/dose/workout math stay as
before. See SEASONAL_APPEARANCE.md for accessibility and refresh behavior.

## Widget navigation (2026-11-01)

Opening Fuel from a widget selects today's diary when no covered editor is open.
This changes the view, not nutrition totals, logged timestamps, goals or Health
credits. Add opens the normal editable food review workflow; it does not log a
food. A held request uses the current local day when it can safely be applied.
No calorie conversion or estimate is introduced by URL handling. The fictional
stale preview uses the same existing two-hour/local-midnight expiry rule as real
snapshots; it does not extend freshness or change sharing consent.

## Weekly review beta

Progress covers seven local calendar dates ending today. Its average includes
each date with saved entries once, including partial, unreviewed, and explicitly
logged zero values. Dates with no entries are excluded. Finished and partial
marks are self-reported and persist until changed or cleared. The coverage strip
shows an empty date whenever it has no entries.

Training Block Review shows finished matching sessions at the same gym across
28 or 56 local dates. The final date is the date the selected workout started.
Working sets use stored kilograms displayed in the selected unit. Food comes
from saved diary entries on each workout's start date.

The diary CSV pilot treats calories and macro grams as supplied per serving.
Each imported row multiplies those values by the supplied quantity in the same
way as a manually logged serving. Missing values require correction.

## Estimated one-rep max on the workout card — implemented 2026-11-15

Under each exercise the workout screen shows the best set from earlier finished workouts and, beside it, "est. 1RM": the highest Epley estimate, weight × (1 + reps ÷ 30), across those sets (D115). A single repetition counts as the weight itself. Warm-up sets and sets above 12 repetitions are left out. RPE is not used. It is an estimate from logged sets, not a suggestion to attempt that load.
