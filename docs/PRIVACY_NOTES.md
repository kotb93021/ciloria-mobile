# Privacy notes (PROMPT 46 — mobile)

What the Ciloria mobile app sends (and does not send) for common features.

## Support message

Support contact (`/support/contact`) includes the user’s message plus **plan/subscription tier** and **app version** (see `supportMetaHint`). This metadata helps triage — it is not a free-form device dump.

## Chat context → Gemini

When chat is opened from a grounded feature, the client may attach a compact `context` / `client_context` payload so replies stay on-topic. Context kinds include:

- **product / face scan** — scan id (+ short product label when known)
- **owned routine** — missing categories / eligible product names (capped)
- **care / treatment course** — course grounding for “this week” questions
- **cycle / safety / daily tip** — small whitelisted client hints when relevant

These payloads are size-capped and sanitized on the client (`chat_context_builders.dart`). They are forwarded so the backend can ground Gemini; they are not a full profile export.

## Tip request

Daily tip fetch (`/insights/today`) may send **`local_date`** and **`tz_offset_minutes`** so the server can refresh on the user’s local midnight. Optional weather fields may also be attached when available. No avatar or gallery photos are included.

## Avatar

Profile / Home avatar is **device-local only** (`LocalAvatarStore` → app documents). It is **never uploaded** to the server.

## Points ledger

My Points loads balance, missions, rewards, and the **points ledger** from authenticated points APIs (`/api/v1/points/...`). Ledger events are account-scoped server data shown in-app; the client does not invent ledger rows offline.

## Data sources (PROMPT 53)

Scan reports no longer show the lookup notice or the Open Beauty Facts line. The attribution lives in **Profile → Data sources** (`DataSourcesRow`, next to the version footer): "Product data: Open Beauty Facts (ODbL)" plus the permanent line "This is not a medical diagnosis and not a substitute for seeing a dermatologist." (reuses `irritationGuidanceNotDiagnosis`). The server still sends `lookup_notice` / `ingredients_source_label`; the app parses but does not render them. Name-lookup reports show only the neutral line «النتيجة دي حسب بيانات المنتج المتاحة.» (`kScanShowNameLookupDataLine`).

## Care course

Care / maintenance courses are **server-driven** (PROMPT 46). The app caches the active course locally for offline display only; create / stop / refresh go through the care-course APIs. Locally planned courses are migrated away and no longer authored on-device.
