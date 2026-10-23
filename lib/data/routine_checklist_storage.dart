import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local per-day step checks + celebration flags. Server stores only
/// morning/evening completed booleans.
class RoutineChecklistStorage {
  static const checksKeyPrefix = 'routine_checks_v1_';
  static const celebratedKeyPrefix = 'routine_celebrated_v1_';

  /// Drop checklist prefs older than [maxAge] (default 90 days).
  static Future<int> pruneOlderThan({
    Duration maxAge = const Duration(days: 90),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cutoffDate = DateTime.now().subtract(maxAge);
    final cutoff = DateTime(cutoffDate.year, cutoffDate.month, cutoffDate.day);
    final dayRe = RegExp(
      r'^(?:routine_checks_v1_|routine_celebrated_v1_).+_(\d{4}-\d{2}-\d{2})_(?:morning|evening)$',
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

  static String _checksKey(String userId, String day, String slot) =>
      '$checksKeyPrefix${userId}_${day}_$slot';

  static String _celebratedKey(String userId, String day, String slot) =>
      '$celebratedKeyPrefix${userId}_${day}_$slot';

  static String todayKey() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }

  static Future<List<bool>> readChecks({
    required String userId,
    required String slot,
    required int stepCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_checksKey(userId, todayKey(), slot));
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
    required String slot,
    required List<bool> checks,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _checksKey(userId, todayKey(), slot),
      jsonEncode(checks),
    );
  }

  static Future<bool> wasCelebrated({
    required String userId,
    required String slot,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_celebratedKey(userId, todayKey(), slot)) ?? false;
  }

  static Future<void> markCelebrated({
    required String userId,
    required String slot,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_celebratedKey(userId, todayKey(), slot), true);
  }
}
