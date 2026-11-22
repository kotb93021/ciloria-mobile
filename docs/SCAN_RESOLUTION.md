# SCAN-1 — scan resolution (Omar product decisions)

## 1) No user-facing ingredient provenance

Ingredient provenance (`source_type`, `source_url`, `status`, `confirmations`, and the former client fields `from_web` / `ingredients_source` / `ingredients_source_label` / `lookup_notice` / `grounding_host`) stays **internal only** (database + `scan_events`).

- API analyze / history responses must not expose those fields.
- AR/EN copy must not say ingredients came from the web / an online source.
- A `web_validated` (or OBF / name-lookup) scored result is served as a **normal report** (`analysis_source=ingredients_from_photo`, no provenance badge or notice).

Profile → Data sources may still attribute Open Beauty Facts as a general product-data source; that is not a per-scan “ingredients from the web” claim.

## 2) Photograph-only ingredients (no manual entry)

There is no type/paste UI, no Form `ingredients_text` analyze path, and no `manual` source_type / private-until-confirmed layer.

The only way she supplies ingredients is by photographing the back label:

1. Unreadable / missing INCI → `needs_back_label` + retake hint.
2. After **2** failed back-label attempts → final honest **no-verdict** message (`scanBackLabelFinalMessage`) and record the product via `POST /scan/missing-products` (`missing_products` table).
