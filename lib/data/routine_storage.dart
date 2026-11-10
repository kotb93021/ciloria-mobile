import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/routine.dart';
import '../models/routine_source.dart';
import '../utils/local_calendar.dart';

class RoutineStorage {
  static String _profileRoutineKey(String userId) =>
      'routine_profile_v1_$userId';
  static String _profileFingerprintKey(String userId) =>
      'routine_profile_fp_v1_$userId';
  static String _productsRoutineKey(String userId) =>
      'routine_products_v1_$userId';
  static String _productsFingerprintKey(String userId) =>
      'routine_products_fp_v1_$userId';
  static String _activeSourceKey(String userId) =>
      'routine_active_source_v1_$userId';
  static String _dailyTipKey(String userId) => 'daily_tip_weather_v1_$userId';
  static String _dailyTipDateKey(String userId) =>
      'daily_tip_weather_date_v1_$userId';

  static String _dailyTipLanguageKey(String userId) =>
      'daily_tip_weather_lang_v1_$userId';
  static String _productsListKey(String userId) =>
      'routine_products_list_v1_$userId';
  static String _routineLanguageKey(String userId) =>
      'routine_language_v1_$userId';

  static String profileFingerprint(
    Map<String, dynamic>? profile, [
    String languageCode = 'ar',
  ]) {
    if (profile == null) {
      return 'general||||$languageCode|normal';
    }
    final skinType = profile['skin_type']?.toString() ?? '';
    final sensitivity = profile['sensitivity_level']?.toString() ?? '';
    final ageRange = profile['age_range']?.toString() ?? '';
    final concern = skinType.isNotEmpty ? skinType : 'general';
    final phase = resolveCyclePhaseKey(profile);
    return '$skinType|$sensitivity|$ageRange|$concern|$languageCode|$phase';
  }

  /// Prefer API `current_phase` (server source of truth). Fallback uses the
  /// same 0-based windows as `compute_cycle_phase` on the backend — never the
  /// old client-only `cycleLength - 14` ovulation rule.
  static String resolveCyclePhaseKey(Map<String, dynamic>? profile) {
    if (profile == null) {
      return 'normal';
    }
    final raw = profile['current_phase']?.toString().trim().toLowerCase();
    if (raw != null &&
        raw.isNotEmpty &&
        raw != 'normal' &&
        const {'menstrual', 'follicular', 'ovulation', 'luteal'}
            .contains(raw)) {
      return raw;
    }

    final cycleLength = int.tryParse(profile['cycle_length']?.toString() ?? '');
    final periodLength =
        int.tryParse(profile['period_length']?.toString() ?? '');
    final startRaw = profile['cycle_start_date']?.toString();
    if (cycleLength == null || periodLength == null || startRaw == null) {
      return raw?.isNotEmpty == true ? raw! : 'normal';
    }
    final start = DateTime.tryParse(startRaw.trim());
    if (start == null) {
      return 'normal';
    }
    final safeCycle = cycleLength.clamp(20, 45);
    final safePeriod = periodLength.clamp(2, 10);
    final today = DateTime.now();
    final startDate = DateTime(start.year, start.month, start.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    final elapsed = todayDate.difference(startDate).inDays;
    if (elapsed < 0) {
      return 'normal';
    }
    final dayIndex = elapsed % safeCycle;
    if (dayIndex < safePeriod) {
      return 'menstrual';
    }
    if (dayIndex < 13) {
      return 'follicular';
    }
    if (dayIndex < 16) {
      return 'ovulation';
    }
    return 'luteal';
  }

  static String productsFingerprint(
    List<String> products,
    String languageCode, {
    String cyclePhase = 'normal',
  }) {
    final normalized = products
        .map((p) => p.trim().toLowerCase())
        .where((p) => p.isNotEmpty)
        .toList()
      ..sort();
    return '${normalized.join('\n')}|$languageCode|$cyclePhase';
  }

  static String _bannerDismissKey(String userId) =>
      'routine_cycle_banner_dismissed_v1_$userId';

  static Future<String?> readDismissedCycleBannerPhase(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_bannerDismissKey(userId));
  }

  static Future<void> saveDismissedCycleBannerPhase(
    String userId,
    String phase,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bannerDismissKey(userId), phase);
  }

  static Future<void> clearDismissedCycleBannerPhase(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_bannerDismissKey(userId));
  }

  static Future<RoutineSnapshot?> readSnapshot(String userId) async {
    final prefs = await SharedPreferences.getInstance();

    Routine? profileRoutine;
    final profileJson = prefs.getString(_profileRoutineKey(userId));
    if (profileJson != null) {
      profileRoutine =
          Routine.fromJson(jsonDecode(profileJson) as Map<String, dynamic>);
    }

    Routine? productsRoutine;
    final productsJson = prefs.getString(_productsRoutineKey(userId));
    if (productsJson != null) {
      productsRoutine =
          Routine.fromJson(jsonDecode(productsJson) as Map<String, dynamic>);
    }

    if (profileRoutine == null && productsRoutine == null) {
      return null;
    }

    final sourceRaw = prefs.getString(_activeSourceKey(userId));
    final activeSource = sourceRaw == RoutineSource.products.name
        ? RoutineSource.products
        : RoutineSource.profile;

    return RoutineSnapshot(
      profileRoutine: profileRoutine,
      profileFingerprint: prefs.getString(_profileFingerprintKey(userId)),
      productsRoutine: productsRoutine,
      productsFingerprint: prefs.getString(_productsFingerprintKey(userId)),
      productsList: prefs.getStringList(_productsListKey(userId)) ?? const [],
      activeSource: activeSource,
      languageCode: prefs.getString(_routineLanguageKey(userId)),
    );
  }

  static Future<void> saveProductsRoutine({
    required String userId,
    required Routine routine,
    required String fingerprint,
    required List<String> products,
    required String languageCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _productsRoutineKey(userId),
      jsonEncode(routine.toJson()),
    );
    await prefs.setString(_productsFingerprintKey(userId), fingerprint);
    await prefs.setStringList(_productsListKey(userId), products);
    await prefs.setString(_routineLanguageKey(userId), languageCode);
  }

  static Future<void> saveProfileRoutine({
    required String userId,
    required Routine routine,
    required String fingerprint,
    required String languageCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _profileRoutineKey(userId),
      jsonEncode(routine.toJson()),
    );
    await prefs.setString(_profileFingerprintKey(userId), fingerprint);
    await prefs.setString(_routineLanguageKey(userId), languageCode);
  }

  static Future<void> saveActiveSource(
    String userId,
    RoutineSource source,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeSourceKey(userId), source.name);
  }

  static Future<void> clearProfileRoutine(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileRoutineKey(userId));
    await prefs.remove(_profileFingerprintKey(userId));
  }

  static Future<void> clearAllForUser(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileRoutineKey(userId));
    await prefs.remove(_profileFingerprintKey(userId));
    await prefs.remove(_productsRoutineKey(userId));
    await prefs.remove(_productsFingerprintKey(userId));
    await prefs.remove(_activeSourceKey(userId));
    await prefs.remove(_dailyTipKey(userId));
    await prefs.remove(_dailyTipDateKey(userId));
    await prefs.remove(_dailyTipLanguageKey(userId));
    await prefs.remove(_productsListKey(userId));
    await prefs.remove(_routineLanguageKey(userId));
    await prefs.remove(_bannerDismissKey(userId));
  }

  static Future<String?> readDailyTipForToday(
    String userId, {
    String? languageCode,
  }) async {
    final entry = await readDailyTipEntry(userId, languageCode: languageCode);
    if (entry == null || entry.isOutdated) return null;
    return entry.tip;
  }

  /// Yesterday's tip for offline display when today's fetch fails (PROMPT 41A).
  static Future<DailyTipCacheEntry?> readStaleDailyTip(
    String userId, {
    String? languageCode,
  }) async {
    final entry = await readDailyTipEntry(userId, languageCode: languageCode);
    if (entry == null || !entry.isOutdated) return null;
    if (entry.tip.trim().isEmpty) return null;
    return entry;
  }

  static Future<DailyTipCacheEntry?> readDailyTipEntry(
    String userId, {
    String? languageCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final tip = prefs.getString(_dailyTipKey(userId));
    if (tip == null || tip.trim().isEmpty) return null;
    final storedDate = prefs.getString(_dailyTipDateKey(userId)) ?? '';
    final storedLang = prefs.getString(_dailyTipLanguageKey(userId)) ?? '';
    if (languageCode != null && storedLang != languageCode) {
      return null;
    }
    final today = _todayKey();
    return DailyTipCacheEntry(
      tip: tip,
      localDate: storedDate,
      languageCode: storedLang,
      isOutdated: storedDate != today,
    );
  }

  static Future<void> saveDailyTip(
    String userId,
    String tip, {
    required String languageCode,
    String? localDate,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dailyTipDateKey(userId), localDate ?? _todayKey());
    await prefs.setString(_dailyTipKey(userId), tip);
    await prefs.setString(_dailyTipLanguageKey(userId), languageCode);
  }

  static Future<void> clearDailyTip(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dailyTipKey(userId));
    await prefs.remove(_dailyTipDateKey(userId));
    await prefs.remove(_dailyTipLanguageKey(userId));
  }

  static String _todayKey() => LocalCalendar.dateKey();
}

class RoutineSnapshot {
  const RoutineSnapshot({
    required this.profileRoutine,
    required this.profileFingerprint,
    required this.productsRoutine,
    required this.productsFingerprint,
    required this.productsList,
    required this.activeSource,
    required this.languageCode,
  });

  final Routine? profileRoutine;
  final String? profileFingerprint;
  final Routine? productsRoutine;
  final String? productsFingerprint;
  final List<String> productsList;
  final RoutineSource activeSource;
  final String? languageCode;
}
