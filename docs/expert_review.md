# Expert review sheet — Routine Safety / irritation

**Where:** `nadara_mobile/docs/expert_review.md`  
**Sources:** `nadara_core/lib/services/conflict_checker_service.py`, `nadara_mobile/lib/l10n/app_localizations.dart`, `nadara_mobile/lib/ui/widgets/irritated_now_sheet.dart`, `nadara_mobile/lib/utils/irritation_engine.dart`, `nadara_mobile/lib/providers/irritation_provider.dart`  
**Generated for clinical sign-off.** Do not flip `reviewed_by_expert` in code until approved.  
Mark each row: **approve** / **change**.

---

## A) Conflict rules (5)

Shared footer (every tip):

| | AR | EN | Approve / change |
|---|----|----|------------------|
| Footer | دي نصيحة عامة، ومش بديل لرأي دكتور الجلدية. | This is general guidance, not a substitute for a dermatologist's advice. | |

| # | Rule id | Families | Guidance | Message AR (template) | Message EN (template) | `reviewed_by_expert` | Approve / change |
|---|---------|----------|----------|------------------------|------------------------|----------------------|------------------|
| 1 | `retinoids__vitamin_c_direct` | retinoids × vitamin_c_direct | `separate_am_pm` (AM: Vit C / PM: retinoid) | نصيحة استخدام: {a} و{b} ممكن يتستخدموا في نفس الروتين، والأحسن في أوقات مختلفة — {am} الصبح و{pm} بالليل. | Usage tip: {a} and {b} can share a routine, but work better at different times — {am} in the morning and {pm} at night. | `False` | |
| 2 | `retinoids__aha` | retinoids × aha | `alternate_nights` | نصيحة استخدام: لو {a} و{b} مع بعض كل يوم، البشرة ممكن تتضايق. جرّبي ليلة {a} وليلة {b}، وراقبي بشرتك. | Usage tip: using {a} and {b} together every day may be a lot. Try {a} one night and {b} the next, and watch your skin. | `False` | |
| 3 | `retinoids__bha` | retinoids × bha | `alternate_nights` | (same AR template as #2) | (same EN template as #2) | `False` | |
| 4 | `retinoids__benzoyl_peroxide` | retinoids × benzoyl_peroxide | `separate_am_pm` (AM: BP / PM: retinoid) | (same AR template as #1) | (same EN template as #1) | `False` | |
| 5 | `salicylic_acid__glycolic_acid` | salicylic_acid × glycolic_acid | `avoid_same_session` | نصيحة استخدام: {a} و{b} الاتنين مقشّرات. الأحسن ما يتحطوش في نفس الجلسة — خليهم في أيام مختلفة. | Usage tip: {a} and {b} are both exfoliants. Better not in the same session — use them on different days. | `False` | |

Already-separated positive (only for `separate_am_pm` when AM/PM slots differ):

| | AR | EN | Approve / change |
|---|----|----|------------------|
| Positive | تمام — روتينك بالفعل بيفصل {am} الصبح و{pm} بالليل. دي نصيحة استخدام كويسة. | Nice — your routine already keeps {am} for morning and {pm} for night. That’s a solid usage tip. | |

Free/Standard basic message (derived; no full guidance):

| | AR | EN | Approve / change |
|---|----|----|------------------|
| Basic | ممكن يحصل تعارض بين {a} و{b} | There may be an interaction between {a} and {b} | |

**Note:** citric acid is intentionally **not** treated as an AHA. vitamin_c × niacinamide emits **no** tip.

---

## B) `TODO(expert-review)` strings (mobile)

File-level: `lib/ui/widgets/irritated_now_sheet.dart` — “all guidance strings below need clinical review.”

| Key | AR | EN | Approve / change |
|-----|----|----|------------------|
| `irritationGuidanceSheetTitle` | خطوات هادية دلوقتي | Gentle steps for now | |
| `irritationGuidanceNotDiagnosis` | ده مش تشخيص طبي، ومش بديل لزيارة دكتورة جلدية. | This is not a medical diagnosis and not a substitute for seeing a dermatologist. | |
| `irritationGuidancePauseNewest` | فكّري توقّفي مؤقتًا أحدث منتج فعّال ضفتيه للروتين. | Consider pausing the most recently added active product in your routine. | |
| `irritationGuidanceKeepSimple` | خلي الروتين بسيط: غسول لطيف + مرطب + واقي شمس. | Keep it simple: gentle cleanser + moisturizer + sunscreen. | |
| `irritationGuidanceReintroduce` | لما تهدى البشرة، رجّعي منتج واحد في كل مرة وراقبي الراحة. | When your skin settles, reintroduce one product at a time and watch comfort. | |
| `irritationGuidanceRedFlags` | لو حصل تورم في الوش أو الشفايف، حرقان أو احمرار شديد أو بينتشر، بثور، ألم، أو مفيش تحسّن بعد كام يوم — روحيلِ دكتورة جلدية. | If you get swelling of the face or lips, severe or spreading burning/redness, blisters, pain, or no improvement after several days — see a dermatologist. | |

(Comment above title: `TODO(expert-review): conservative guidance copy — not a diagnosis.`)

---

## C) Irritation detective — thresholds (plain language)

Source: `lib/utils/irritation_engine.dart` + signal weights in `irritation_provider.dart`.

| Setting | Value | Plain language | Approve / change |
|---------|-------|----------------|------------------|
| Look-back | **72 hours** | Only product uses in the 72h **before** an irritation signal count toward a link. Uses after the signal do not. | |
| Min uses | **3** | A product needs at least 3 eligible logged uses before it can appear as a finding. | |
| Min irritation links | **2** | At least 2 of those uses must fall inside a signal’s 72h window. | |
| Signals that count | `comfort`, `faceScan`, `manual` | Comfort self-report, face-scan dip, and “irritated now” all create signals. Step-text / index-guess usage logs are **not** eligible for correlation. | |
| Manual weight | **1** | “Irritated now” is stored with weight 1. | |
| Face-scan weight | **2** | Face-scan dips are stored with weight 2 (heavier intent). Correlation currently counts **linked uses**, not a weighted sum of signal weights. | |
| Comfort weight | **1** | Comfort “not fine” signals use weight 1. | |

Nothing is shown below these hard gates (silent). Findings prefer shared INCI across ≥2 qualifying products, then products by hit rate.

---

## Sign-off

| Reviewer | Date | Notes |
|----------|------|-------|
| | | |
