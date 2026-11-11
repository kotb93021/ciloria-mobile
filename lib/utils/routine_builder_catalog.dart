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

/// English fallback look-for hint. Prefer [AppLocalizations.ownedProductsLookForHint].
String lookForHintForCategory(String key, {required bool isArabic}) {
  // Arabic UI copy lives in l10n; keep this English-only for non-widget callers.
  if (isArabic) {
    // Callers with locale should use AppLocalizations; English is a safe fallback.
  }
  switch (toCanonicalRoutineCategory(key)) {
    case 'cleansers_removers':
      return 'A gentle cleanser that cleans without a tight feel.';
    case 'toners_mists':
      return 'A light toner or mist that feels calm after cleansing.';
    case 'serums_treatments':
      return 'A serum that clearly supports one focus.';
    case 'exfoliators':
      return 'A gentle exfoliant used on spaced evenings.';
    case 'moisturizers_barrier':
      return 'A moisturizer that keeps comfort morning and night.';
    case 'sun_care':
      return 'A daily sun product that feels comfortable on skin.';
    case 'eye_care':
      return 'Light eye care without a heavy feel.';
    case 'masks_extras':
      return 'An occasional mask for calm or moisture.';
    default:
      return 'A product that fits this category and passed your scan.';
  }
}
