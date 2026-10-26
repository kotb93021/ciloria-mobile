import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/routine_windows.dart';

/// Local per-window step checks + celebration flags.
///
/// Keys use [windowKey] (`YYYY-MM-DDam` / `YYYY-MM-DDpm`). Legacy keys
/// (`…_{day}_morning` / `…_evening`) are read as a fallback so upgrades
/// do not crash or lose today's checks.
class RoutineChecklistStorage {
  static const checksKeyPrefix = 'routine_checks_v1_';
  static const celebratedKeyPrefix = 'routine_celebrated_v1_';

  /// Drop checklist prefs older than [maxAge] (default 90 days).
  static Future<int> pruneOlderThan({
    Duration maxAge = const Duration(days: 90),
    DateTime Function()? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final clock = now ?? DateTime.now;
    final cutoffDate = clock().subtract(maxAge);
    final cutoff = DateTime(cutoffDate.year, cutoffDate.month, cutoffDate.day);
    final dayRe = RegExp(
      r'^(?:routine_checks_v1_|routine_celebrated_v1_).+_'
      r'(\d{4}-\d{2}-\d{2})(?:am|pm|_(?:morning|evening))$',
    );

    var removed = 0;
    for (final key in prefs.getKeys().toList()) {
      final match = dayRe.firstMatch(key);
      if (match == null) {
        continue;
      }
      final day = DateTime.tryParse(match.group(1)!);
      if (day == null) {
        continue;
      }
      if (day.isBefore(cutoff)) {
        await prefs.remove(key);
        removed += 1;
      }
    }
    return removed;
  }

  static String _checksKey(String userId, String windowKey) =>
      '$checksKeyPrefix${userId}_$windowKey';

  static String _celebratedKey(String userId, String windowKey) =>
      '$celebratedKeyPrefix${userId}_$windowKey';

  static String _legacyChecksKey(String userId, String day, String slot) =>
      '$checksKeyPrefix${userId}_${day}_$slot';

  static String _legacyCelebratedKey(String userId, String day, String slot) =>
      '$celebratedKeyPrefix${userId}_${day}_$slot';

  /// Calendar today (local) — prefer [windowKey] from [currentWindow] for storage.
  static String todayKey({DateTime Function()? now}) {
    final n = (now ?? DateTime.now)();
    return formatWindowDateKey(n);
  }

  static Future<List<bool>> readChecks({
    required String userId,
    required String windowKey,
    required int stepCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_checksKey(userId, windowKey));
    if (raw == null || raw.isEmpty) {
      final (day, slot) = legacyFromWindowKey(windowKey);
      raw = prefs.getString(_legacyChecksKey(userId, day, slot));
    }
    if (raw == null || raw.isEmpty) {
      return List<bool>.filled(stepCount, false);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return List<bool>.filled(stepCount, false);
      }
      final list = decoded.map((e) => e == true).toList();
      if (list.length >= stepCount) {
        return list.take(stepCount).toList();
      }
      return [
        ...list,
        ...List<bool>.filled(stepCount - list.length, false),
      ];
    } catch (_) {
      return List<bool>.filled(stepCount, false);
    }
  }

  static Future<void> saveChecks({
    required String userId,
    required String windowKey,
    required List<bool> checks,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _checksKey(userId, windowKey),
      jsonEncode(checks),
    );
  }

  static Future<bool> wasCelebrated({
    required String userId,
    required String windowKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final modern = prefs.getBool(_celebratedKey(userId, windowKey));
    if (modern != null) {
      return modern;
    }
    final (day, slot) = legacyFromWindowKey(windowKey);
    return prefs.getBool(_legacyCelebratedKey(userId, day, slot)) ?? false;
  }

  static Future<void> markCelebrated({
    required String userId,
    required String windowKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_celebratedKey(userId, windowKey), true);
  }
}
