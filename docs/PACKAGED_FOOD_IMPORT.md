# Importing ordinary branded foods

## Current catalog — second expansion, November 19, 2026

The current bundle contains 402,991 eligible products from USDA's October 29,
2026 Branded release, plus one additional identity in the reviewed supplement
(402,992 distinct matches after exact-GTIN overrides). The new source and GS1
unit-code normalization add 114,074 database GTINs compared with the prior
April catalog; 98 previous IDs are absent under the newer source's eligibility
rules. Existing diary snapshots are not changed. The database is 81,235,968 bytes.

The importer now recognizes GRM as g and MLT as mL, following GS1 T0055. These
are exact unit aliases, not density/serving estimates. GM/MG/IU/MC and missing
units remain unsupported. Source serving quantity, calorie/macronutrient
completeness and latest-version rules still apply. The October dataset alone
with the old two-unit parser would yield 288,534 records; the alias-aware build
yields 402,991. See `docs/evidence/packaged-import/unit-code-refresh.json`.

The bounded reader/importer accepts at most 500,000 rows; file size remains
bounded near 96 MB. The separate reviewed Fairlife/Oikos records retain priority.
The historical convenience basket now has 5/6 local matches; this does not
establish a market-wide hit rate or test optical camera behavior.

## Coverage expansion — November 19, 2026

The offline barcode catalog now includes 289,015 eligible products from the same
pinned USDA April 2026 release, plus two additional barcode identities from the
reviewed label supplement (289,017 distinct local identities total). The
previous 50,000-product cutoff omitted 239,015 eligible records; none are now
omitted by the size limit. The database is 57,421,824 bytes. Reader/import bounds
remain explicit: 350,000 records and a roughly 96 MB file limit.

The supplement retains Oikos and now supplies manufacturer-verified chocolate
Core Power 26 g (UPC 811620021951) and Elite 42 g (UPC 811620020633), each per
414 mL bottle. Fairlife provides the nutritional facts; the matching Target
listings identify the single-bottle UPCs. Unknown gram mass stays blank.
See `verification/UPC_EXPANSION_2026-11-19.md` for sources and verification.

This is a substantial expansion, not full retail coverage. The pinned source
still excludes incomplete/ambiguous records and does not establish today's
package facts. The six historical convenience samples now have 3/6 local hits;
this is a regression basket, not a market coverage estimate. Online providers
remain unconfigured and existing personal logs are unchanged.

## Original import workflow


The name-search screen now searches the existing 50,000 USDA Branded barcode
records as well as generic USDA foods and personal foods. A reviewed per-serving
label supplement adds missing products and supersedes stale barcode records.
Both search and scanning open the existing editable nutrition review before Add.

Give Gemini [this prompt](templates/packaged-food/GEMINI_PROMPT.md) and
[this blank CSV](templates/packaged-food/label-food-template.csv).
The [reviewed example](templates/packaged-food/reviewed-label-foods.csv) is the
source-backed Oikos Pro vanilla 5.3 oz cup, not a template of guessed values for
other flavors. The data format keeps the complete serving, macros, GTIN evidence
and source date together. Unknown grams and unknown barcodes stay blank.

Stage and check a delivered batch:

```sh
python3 scripts/import_label_foods.py --csv /path/from-gemini.csv \
  --output /tmp/caliber-label-review.json
```

The app rejects this unreviewed output. Inspect the facts, exact variant/serving,
GTIN identity, source dates and any source conditions. Resolve conflicts. Then a
maintainer may record the completed review:

```sh
python3 scripts/import_label_foods.py --csv /path/reviewed-complete-collection.csv \
  --reviewed --output 'Caliber (DEV)/Resources/LabelFoods.json'
python3 scripts/import_label_foods.py --csv /path/reviewed-complete-collection.csv \
  --reviewed --output 'Caliber (DEV)/Resources/LabelFoods.json' --check
```

This command replaces the supplement; include existing reviewed rows in the
complete collection. It does not rewrite the 50,000-product database or personal
logs. The first supplement supports up to 1,000 reviewed rows. Deliver research
in small batches and maintain one consolidated reviewed CSV; larger scale belongs
in the public catalog build pipeline. Do not discard the existing rows when
adding a batch. Approval is a factual review record, not an AI truth guarantee.

## Oikos correction

The previous pinned USDA row for UPC 036632042552 stored 140 kcal/20 P/8 C/3 F
as per 100 g with a 240 g serving. Applying that basis produced 336 kcal and
48 g protein. The [current manufacturer page](https://www.oikos.com/all-products/pro-yogurt-cultured-ultra-filtered-milk/product/vanilla/)
states 130 kcal/20 P/6 C/3 F for 1 cup (150 g), confirmed by
[Danone Food Service](https://www.danoneawayfromhome.com/food-service-products/dannon-oikos-pro-greek-yogurt-vanilla/).
[Target](https://www.target.com/p/-/A-81995727) identifies this UPC and still lists
an older 140 kcal/8 C label for 150 g. The supplement uses the manufacturer
facts, records this discrepancy, and asks the person to compare the package.
No other flavor, tub, drink or multipack is silently assigned these numbers.

## Barcode coverage

Camera input supports UPC-A (delivered as leading-zero EAN-13), EAN-13, EAN-8,
GTIN-14 and now UPC-E with explicit symbology-aware expansion. Manual entry
remains full numeric GTIN; an eight-digit manual entry is EAN-8, not a guess at
compressed UPC-E. Invalid checksums/all-zero codes are rejected. Images never
leave the camera. Online fallback remains unconfigured as before.

See [barcode-coverage.json](evidence/packaged-import/barcode-coverage.json).
The audit covers every bundled identifier and its equivalent padded forms. A
six-SKU convenience sample across yogurt, protein shakes, soda, pasta, peanut
butter and cereal has 2 local hits/6. This is not a market coverage estimate.
Code decoding, database matches and nutrition correctness are separate checks.
The next step is to fill the documented misses and collect an independent,
larger SKU basket; a physical iPhone must still test focus, glare, curved packs,
low light, denied camera permission, background/retry and real UPC-E labels.
Simulator/manual-code tests do not certify physical-camera performance.
