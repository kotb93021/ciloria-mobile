import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persisted offline queue for `app_open` events only (max 3, deduped).
class PointsOfflineQueue {
  PointsOfflineQueue._();

  static const _maxItems = 3;
  static String _key(String userId) => 'points_app_open_queue_v1_$userId';

  static Future<List<Map<String, dynamic>>> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final items = <Map<String, dynamic>>[];
      for (final e in decoded) {
        if (e is Map<String, dynamic>) {
          items.add(e);
        } else if (e is Map) {
          items.add(Map<String, dynamic>.from(e));
        }
      }
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(
    String userId,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(userId), jsonEncode(items));
  }

  static Future<void> clear(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(userId));
  }

  /// Clear all queued keys (logout / account deletion).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs.getKeys().where((k) => k.startsWith('points_app_open_queue_v1_'));
    for (final k in keys) {
      await prefs.remove(k);
    }
  }

  /// Enqueue; dedupe by idempotency_key; drop older than yesterday (local);
  /// keep at most [_maxItems] (newest preferred).
  static Future<List<Map<String, dynamic>>> enqueue({
    required String userId,
    required String dayKey,
    required int utcOffsetMinutes,
    required String idempotencyKey,
    DateTime? nowLocal,
  }) async {
    final now = nowLocal ?? DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    var items = await load(userId);
    items = items.where((e) {
      final dk = (e['day_key'] ?? '').toString();
      return dk == today || dk == yesterday;
    }).toList();
    items.removeWhere(
      (e) => (e['idempotency_key'] ?? '').toString() == idempotencyKey,
    );
    items.add({
      'event_type': 'app_open',
      'day_key': dayKey,
      'utc_offset_minutes': utcOffsetMinutes,
      'idempotency_key': idempotencyKey,
    });
    if (items.length > _maxItems) {
      items = items.sublist(items.length - _maxItems);
    }
    await save(userId, items);
    return items;
  }

  static Future<List<Map<String, dynamic>>> pruneStale({
    required String userId,
    DateTime? nowLocal,
  }) async {
    final now = nowLocal ?? DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    final items = await load(userId);
    final kept = items.where((e) {
      final dk = (e['day_key'] ?? '').toString();
      return dk == today || dk == yesterday;
    }).toList();
    if (kept.length != items.length) {
      await save(userId, kept);
    }
    return kept;
  }

  static Future<void> removeByKey({
    required String userId,
    required String idempotencyKey,
  }) async {
    final items = await load(userId);
    items.removeWhere(
      (e) => (e['idempotency_key'] ?? '').toString() == idempotencyKey,
    );
    await save(userId, items);
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}