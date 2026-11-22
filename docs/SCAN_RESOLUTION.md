# SCAN-1 MAIN — mobile scan resolution

## No provenance UI

No `from_web` / `lookup_notice` / `ingredients_source` / `grounding_host` in UI.

## No back-label request (MAIN)

The new build never asks for a back-label photo. Legacy API code `needs_back_label` maps immediately to the final honest message and `POST /scan/missing-products`.

Strings:

- multiple products: `scanMultipleProductsMessage`
- can't read name: `scanCantReadProductMessage`
- none / final: `scanBackLabelFinalMessage` (neutral wording)

Additive parse: `needs_single_product`, `retake_hint`, `category_resolved` (null-safe).
