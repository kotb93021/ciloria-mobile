import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/irritation_models.dart';

/// Local persistence for irritation detective (usage, comfort, signals, suspects).
class IrritationStorage {
  static String _usageKey(String userId) => 'irritation_usage_v1_$userId';
  static String _comfortKey(String userId) => 'irritation_comfort_v1_$userId';
  static String _signalsKey(String userId) => 'irritation_signals_v1_$userId';
  static String _suspectsKey(String userId) =>
      'personal_suspect_ingredients_v1_$userId';
  static String _findingsCacheKey(String userId) =>
      'irritation_findings_cache_v1_$userId';
  static String _comfortPromptedKey(String userId, String day, String slot) =>
      'irritation_comfort_prompted_v1_${userId}_${day}_$slot';

  /// Once per calendar day (any slot) — softer than per-slot prompting.
  static String _comfortPromptedDayKey(String userId, String day) =>
      'irritation_comfort_prompted_day_v1_${userId}_$day';

  static final _rand = Random();

  static String _newId() =>
      '${DateTime.now().millisecondsSinceEpoch}_${_rand.nextInt(1 << 20)}';

  static Future<List<ProductUsageEvent>> readUsage(String userId) async {
    return _readList(userId, _usageKey(userId), ProductUsageEvent.fromJson);
  }

  static Future<void> appendUsage(
    String userId,
    ProductUsageEvent event,
  ) async {
    final list = await readUsage(userId);
    // Dedupe same product+slot+day+step if already logged today.
    final day = _dayKey(event.usedAt);
    final exists = list.any(
      (e) =>
          e.productKey == event.productKey &&
          e.slot == event.slot &&
          e.stepIndex == event.stepIndex &&
          _dayKey(e.usedAt) == day,
    );
    if (exists) {
      return;
    }
    list.add(event);
    // Keep ~120 days of history.
    final cutoff = DateTime.now().subtract(const Duration(days: 120));
    final trimmed = list.where((e) => e.usedAt.isAfter(cutoff)).toList();
    await _writeList(userId, _usageKey(userId), trimmed.map((e) => e.toJson()));
  }

  static Future<ProductUsageEvent> logProductUse({
    required String userId,
    required String productKey,
    required String productName,
    required String slot,
    required int stepIndex,
    String stepLabel = '',
    String ingredientsText = '',
    ProductLinkage linkage = ProductLinkage.stepText,
    DateTime? usedAt,
  }) async {
    final event = ProductUsageEvent(
      id: _newId(),
      productKey: productKey,
      productName: productName,
      usedAt: usedAt ?? DateTime.now(),
      slot: slot,
      stepIndex: stepIndex,
      stepLabel: stepLabel,
      ingredientsText: ingredientsText,
      linkage: linkage,
    );
    await appendUsage(userId, event);
    return event;
  }

  static Future<List<ComfortReport>> readComfort(String userId) async {
    return _readList(userId, _comfortKey(userId), ComfortReport.fromJson);
  }

  static Future<void> saveComfortReport({
    required String userId,
    required String slot,
    required bool irritated,
  }) async {
    final list = await readComfort(userId);
    list.add(
      ComfortReport(
        id: _newId(),
        reportedAt: DateTime.now(),
        slot: slot,
        irritated: irritated,
      ),
    );
    final cutoff = DateTime.now().subtract(const Duration(days: 120));
    final trimmed = list.where((e) => e.reportedAt.isAfter(cutoff)).toList();
    await _writeList(
      userId,
      _comfortKey(userId),
      trimmed.map((e) => e.toJson()),
    );
  }

  /// [windowDateKey] must be the routine-window date (`windowKey` date part),
  /// not the wall-clock calendar day — evening after midnight stays same day.
  static Future<bool> wasComfortPrompted({
    required String userId,
    required String slot,
    required String windowDateKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final day = windowDateKey.trim();
    if (day.isEmpty) {
      return false;
    }
    if (prefs.getBool(_comfortPromptedDayKey(userId, day)) == true) {
      return true;
    }
    return prefs.getBool(_comfortPromptedKey(userId, day, slot)) ?? false;
  }

  static Future<void> markComfortPrompted({
    required String userId,
    required String slot,
    required String windowDateKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final day = windowDateKey.trim();
    if (day.isEmpty) {
      return;
    }
    await prefs.setBool(_comfortPromptedKey(userId, day, slot), true);
    await prefs.setBool(_comfortPromptedDayKey(userId, day), true);
  }

  static Future<List<IrritationSignal>> readSignals(String userId) async {
    return _readList(userId, _signalsKey(userId), IrritationSignal.fromJson);
  }

  static Future<void> appendSignal(
    String userId,
    IrritationSignal signal,
  ) async {
    final list = await readSignals(userId);
    list.add(signal);
    final cutoff = DateTime.now().subtract(const Duration(days: 120));
    final trimmed = list.where((e) => e.at.isAfter(cutoff)).toList();
    await _writeList(
      userId,
      _signalsKey(userId),
      trimmed.map((e) => e.toJson()),
    );
  }

  static Future<IrritationSignal> addSignal({
    required String userId,
    required IrritationSignalKind kind,
    required int weight,
    String note = '',
    DateTime? at,
  }) async {
    final signal = IrritationSignal(
      id: _newId(),
      at: at ?? DateTime.now(),
      kind: kind,
      weight: weight,
      note: note,
    );
    await appendSignal(userId, signal);
    return signal;
  }

  static Future<List<String>> readSuspectIngredients(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_suspectsKey(userId)) ?? const [];
  }

  static Future<void> addSuspectIngredients(
    String userId,
    Iterable<String> names,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_suspectsKey(userId)) ?? <String>[])
        .map(_normIngredient)
        .where((e) => e.isNotEmpty)
        .toSet();
    for (final name in names) {
      final n = _normIngredient(name);
      if (n.length >= 3) {
        current.add(n);
      }
    }
    final sorted = current.toList()..sort();
    await prefs.setStringList(_suspectsKey(userId), sorted);
  }

  static Future<void> removeSuspectIngredient(
    String userId,
    String name,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_suspectsKey(userId)) ?? <String>[];
    final target = _normIngredient(name);
    current.removeWhere((e) => _normIngredient(e) == target);
    await prefs.setStringList(_suspectsKey(userId), current);
  }

  static Future<void> cacheFindings(
    String userId,
    List<IrritationFinding> findings,
  ) async {
    await _writeList(
      userId,
      _findingsCacheKey(userId),
      findings.map((e) => e.toJson()),
    );
  }

  static Future<List<IrritationFinding>> readCachedFindings(
    String userId,
  ) async {
    return _readList(
      userId,
      _findingsCacheKey(userId),
      IrritationFinding.fromJson,
    );
  }

  static String _dayKey(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  static String _normIngredient(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static Future<List<T>> _readList<T>(
    String userId,
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }
      return decoded
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _writeList(
    String userId,
    String key,
    Iterable<Map<String, dynamic>> rows,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(rows.toList()));
  }
}
