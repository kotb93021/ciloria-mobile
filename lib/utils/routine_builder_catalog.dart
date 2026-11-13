/// PROMPT 42B/46 — owned-products routine builder catalog (deterministic).
library;

/// Official 8 product categories (server + mobile SoT).
const List<String> kRoutineBuilderCategoryKeys = [
  'cleansers_removers',
  'toners_mists',
  'serums_treatments',
  'exfoliators',
  'moisturizers_barrier',
  'sun_care',
  'eye_care',
  'masks_extras',
];

/// Legacy short keys → canonical (old local caches / history heuristics).
const Map<String, String> kRoutineBuilderLegacyToCanonical = {
  'cleanser': 'cleansers_removers',
  'cleansers': 'cleansers_removers',
  'toner': 'toners_mists',
  'mist': 'toners_mists',
  'treatment': 'serums_treatments',
  'serum': 'serums_treatments',
  'exfoliant': 'exfoliators',
  'exfoliator': 'exfoliators',
  'moisturizer': 'moisturizers_barrier',
  'moisturiser': 'moisturizers_barrier',
  'sunscreen': 'sun_care',
  'spf': 'sun_care',
  'mask': 'masks_extras',
  'masks': 'masks_extras',
  'eye': 'eye_care',
};

String toCanonicalRoutineCategory(String raw) {
  final n = raw.trim().toLowerCase();
  if (n.isEmpty) return 'unknown';
  if (kRoutineBuilderCategoryKeys.contains(n)) return n;
  return kRoutineBuilderLegacyToCanonical[n] ?? n;
}

const int kRoutineBuilderMaxGoals = 3;

/// General goal ids when no face scan is available.
const List<String> kRoutineBuilderGeneralGoalIds = [
  'clearer_look',
  'even_tone',
  'soft_glow',
  'hydration',
  'calm_comfort',
  'barrier_support',
  'oil_balance',
  'gentle_texture',
];

/// Face-scan concern → goal id mapping (English concern codes from server).
String? mapConcernToGoalId(String raw) {
  final t = raw.toLowerCase().trim();
  if (t.contains('acne')) return 'clearer_look';
  if (t.contains('pigment')) return 'even_tone';
  if (t.contains('dull') || t.contains('radiance') || t.contains('glow')) {
    return 'soft_glow';
  }
  if (t.contains('hydrat') || t.contains('dry')) return 'hydration';
  if (t.contains('red') || t.contains('sensitiv')) return 'calm_comfort';
  if (t.contains('barrier') || t.contains('tight')) return 'barrier_support';
  if (t.contains('oil') || t.contains('shine')) return 'oil_balance';
  if (t.contains('texture') || t.contains('pore')) return 'gentle_texture';
  return null;
}

/// Goal ids for builder chips from free-form prefill values (goal ids,
/// concern codes). Display labels never match and are dropped, so they can
/// never occupy one of the 3 goal slots.
List<String> goalIdsFromPrefill(Iterable<String> raw) {
  final out = <String>[];
  for (final value in raw) {
    final v = value.trim();
    if (v.isEmpty) continue;
    final id = kRoutineBuilderGeneralGoalIds.contains(v)
        ? v
        : mapConcernToGoalId(v);
    if (id != null && !out.contains(id)) out.add(id);
    if (out.length >= kRoutineBuilderMaxGoals) break;
  }
  return out;
}
