/// PROMPT 55A — sensitivity mode + trigger codes (mirrors the core API).
///
/// `sensitivity_mode`: none | all | specific
/// `sensitivity_triggers`: subset of [kSensitivityTriggerCodes] (only when
/// mode == specific). Legacy `sensitivity_level` is derived: all => high,
/// anything else => low.
library;

const String kSensitivityModeNone = 'none';
const String kSensitivityModeAll = 'all';
const String kSensitivityModeSpecific = 'specific';

const List<String> kSensitivityModes = [
  kSensitivityModeAll,
  kSensitivityModeNone,
  kSensitivityModeSpecific,
];

/// Exactly 5 triggers, in display order.
const List<String> kSensitivityTriggerCodes = [
  'fragrance',
  'vitamin_c',
  'retinoids',
  'acids',
  'essential_oils',
];

/// Legacy level sent next to the new fields (old servers / old readers).
String legacySensitivityLevelForMode(String mode) =>
    mode == kSensitivityModeAll ? 'high' : 'low';

/// Skin-type quiz → mode. The quiz only ever yields all / none.
String sensitivityModeFromQuizLevel(String? level) {
  final l = (level ?? '').trim().toLowerCase();
  return (l == 'high' || l == 'sensitive')
      ? kSensitivityModeAll
      : kSensitivityModeNone;
}

/// Keeps only known codes, in canonical order, without duplicates.
List<String> normalizeSensitivityTriggers(Iterable<dynamic>? raw) {
  if (raw == null) return const [];
  final wanted = raw.map((e) => e.toString().trim().toLowerCase()).toSet();
  return [
    for (final code in kSensitivityTriggerCodes)
      if (wanted.contains(code)) code,
  ];
}

/// Mode from a profile map. Uses `sensitivity_mode` when valid, otherwise
/// the legacy `sensitivity_level` (high / sensitive => all, else none).
/// Returns null when the profile has no sensitivity data at all.
String? sensitivityModeFromProfile(Map<String, dynamic>? profile) {
  if (profile == null) return null;
  final raw = profile['sensitivity_mode']?.toString().trim().toLowerCase();
  if (raw != null && kSensitivityModes.contains(raw)) {
    return raw;
  }
  final level = profile['sensitivity_level']?.toString().trim();
  if (level == null || level.isEmpty) return null;
  return sensitivityModeFromQuizLevel(level);
}

/// Triggers from a profile map (empty unless mode == specific).
List<String> sensitivityTriggersFromProfile(Map<String, dynamic>? profile) {
  if (profile == null) return const [];
  if (sensitivityModeFromProfile(profile) != kSensitivityModeSpecific) {
    return const [];
  }
  final raw = profile['sensitivity_triggers'];
  return raw is List ? normalizeSensitivityTriggers(raw) : const [];
}

/// Request fields shared by register / profile save.
Map<String, dynamic> sensitivityPayload({
  required String mode,
  required Iterable<String> triggers,
}) {
  return {
    'sensitivity_mode': mode,
    'sensitivity_triggers': mode == kSensitivityModeSpecific
        ? normalizeSensitivityTriggers(triggers)
        : const <String>[],
    'sensitivity_level': legacySensitivityLevelForMode(mode),
  };
}
