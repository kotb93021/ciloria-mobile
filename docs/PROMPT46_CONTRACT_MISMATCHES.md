# PROMPT 46 — contract fixture mismatches

## Status

`C:\Users\omar\Desktop\nadara_core\tests\fixtures\contract\` **does not exist yet** (checked while implementing mobile PROMPT 46). No JSON fixtures were copied into `test/fixtures/contract/`.

Mobile ships a **skipping stub** at `test/contract/contract_fixtures_stub_test.dart` that fails closed with a clear message until core publishes contract fixtures.

## Known shape notes (manual, not fixture-diffed)

| Area | Mobile parser | Core note |
|------|---------------|-----------|
| `ScanGuidance.why` / `scan_next` | Parsed in `ScanGuidance.fromJson` (PROMPT 46 C3) | Core `ScanGuidance` model exposes `why` + `scan_next` |
| Care course `focus[].look_for` | Accepts string list **or** `{ingredient_type, why}` maps | Prefer copying fixtures once core dumps them |
| Points ledger / rewards | Existing points model parsers | Awaiting contract dump for regression lock |

## When fixtures land

1. Copy JSON from core `tests/fixtures/contract/` → `test/fixtures/contract/`.
2. Replace the stub with real `test/contract/*` parser tests using mobile models.
3. Record any field the mobile parser ignores or renames in this file.
