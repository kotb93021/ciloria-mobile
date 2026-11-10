/// PROMPT 42B — owned-products routine builder catalog (deterministic).

/// Display order for the 8 shelf categories (+ unknown handled separately).
const List<String> kRoutineBuilderCategoryKeys = [
  'cleanser',
  'toner',
  'treatment',
  'exfoliant',
  'moisturizer',
  'sunscreen',
  'eye_care',
  'mask',
];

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

/// Face-scan concern → goal id mapping.
String? mapConcernToGoalId(String raw) {
  final t = raw.toLowerCase().trim();
  if (t.contains('acne') || t.contains('حبوب') || t.contains('بثور')) {
    return 'clearer_look';
  }
  if (t.contains('pigment') || t.contains('بقع') || t.contains('تصبغ')) {
    return 'even_tone';
  }
  if (t.contains('dull') ||
      t.contains('radiance') ||
      t.contains('glow') ||
      t.contains('بهتان') ||
      t.contains('إشراق')) {
    return 'soft_glow';
  }
  if (t.contains('hydrat') || t.contains('dry') || t.contains('جفاف')) {
    return 'hydration';
  }
  if (t.contains('red') || t.contains('sensitiv') || t.contains('احمرار')) {
    return 'calm_comfort';
  }
  if (t.contains('barrier') || t.contains('tight')) {
    return 'barrier_support';
  }
  if (t.contains('oil') || t.contains('shine') || t.contains('لمعان')) {
    return 'oil_balance';
  }
  if (t.contains('texture') || t.contains('pore') || t.contains('مسام')) {
    return 'gentle_texture';
  }
  return null;
}

/// One-line "what to look for" when a category is empty (TODO expert-review).
String lookForHintForCategory(String key, {required bool isArabic}) {
  switch (key) {
    case 'cleanser':
      return isArabic
          ? 'غسول لطيف ينظّف من غير إحساس شدّ.'
          : 'A gentle cleanser that cleans without a tight feel.';
    case 'toner':
      return isArabic
          ? 'تونر أو رذاذ خفيف يهدّي بعد الغسول.'
          : 'A light toner or mist that feels calm after cleansing.';
    case 'treatment':
      return isArabic
          ? 'سيروم يركّز على هدف واحد بوضوح.'
          : 'A serum that clearly supports one focus.';
    case 'exfoliant':
      return isArabic
          ? 'تقشير لطيف تستخدمينه على فترات متباعدة.'
          : 'A gentle exfoliant used on spaced evenings.';
    case 'moisturizer':
      return isArabic
          ? 'مرطب يثبّت الراحة صباحًا ومساءً.'
          : 'A moisturizer that keeps comfort morning and night.';
    case 'sunscreen':
      return isArabic
          ? 'واقي شمس يومي مريح على البشرة.'
          : 'A daily sun product that feels comfortable on skin.';
    case 'eye_care':
      return isArabic
          ? 'عناية خفيفة حول العين من غير ثقل.'
          : 'Light eye care without a heavy feel.';
    case 'mask':
      return isArabic
          ? 'ماسك إضافي للتهدئة أو الترطيب أحيانًا.'
          : 'An occasional mask for calm or moisture.';
    default:
      return isArabic
          ? 'منتج يناسب هذه الفئة ومرّ بفحصكِ.'
          : 'A product that fits this category and passed your scan.';
  }
}
