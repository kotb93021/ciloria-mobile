# PROMPT 46 — contract fixture mismatches

Fixtures live in `test/fixtures/contract/` (synced from
`nadara_core/tests/fixtures/contract/` via `scripts/sync_contract_fixtures.ps1`).

Parser coverage: `test/contract/prompt46_contract_parsers_test.dart`.

## Mismatches found and fixed

| # | Area | Problem | Fix side |
|---|------|---------|----------|
| 1 | Routine candidates categories | Core returns the **8 canonical** keys (`cleansers_removers`, …). Mobile `kRoutineBuilderCategoryKeys` still used legacy short keys (`cleanser`, …), so products were dropped. | **Mobile** — catalog + labels now canonical; legacy aliases kept for caches. |
| 2 | Candidate product label | Core items use `display_name`; mobile parser only read `label`/`name`/`product_label`. | **Mobile** — accept `display_name`. |
| 3 | Unknown products bucket | Core uses top-level `unknown_category`; mobile only looked inside `categories.unknown`. | **Mobile** — also read `unknown_category`. |
| 4 | Scan guidance `why` / `scan_next` | Core added fields; mobile `ScanGuidance` lacked them. | **Mobile** — parse + render (PROMPT 46 C3). |
| 5 | `needs_better_photo` | Error body had no guidance. | **Core** — attach non-empty `guidance` on that error. |
| 6 | Points rules/summary | No HTTP surface for rules/summary in contract. | **Core** — added `GET /api/v1/points/rules` and `/points/summary`. |
| 7 | `care_course_current_none` | Body is JSON `null`. | **Both** — mobile test asserts null; parser must not call `fromServer` on null. |
| 8 | Category chip / owned-builder titles | Labels only covered legacy keys → raw snake_case would show. | **Mobile** — l10n switches accept canonical + legacy. |

## Still noting (not blockers)

| Area | Note |
|------|------|
| Care course `plan` nesting | Server returns both top-level fields and nested `plan`; mobile `fromServer` prefers top-level then `plan`. |
| Chat error codes | Fixture is a map of envelopes (`status` + `body`); not a single model class. |
| Daily tip | No dedicated Dart model — tip string is used directly from API map. |
| Points rules | No dedicated Dart model — contract test asserts halved values on raw JSON. |

## Regenerating

1. Core: `python -m pytest tests/test_prompt46_contract_fixtures.py::test_write_contract_fixtures -q`
2. Core: `.\scripts\sync_contract_fixtures.ps1`
3. Mobile: `flutter test test/contract/`
