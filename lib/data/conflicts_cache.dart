import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ingredient_conflict.dart';

/// Local cache for `/api/v1/conflicts/check` (6h TTL + fingerprint).
class ConflictsCache {
  static const maxAge = Duration(hours: 6);

  static String _payloadKey(String userId) => 'conflicts_check_cache_v1_$userId';

  static Future<ConflictCheckResult?> readIfFresh({
    required String userId,
    required String fingerprint,
    DateTime Function() now = DateTime.now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_payloadKey(userId));
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if ((map['fingerprint'] ?? '').toString() != fingerprint) {
        return null;
      }
      final cachedAt =
          DateTime.tryParse((map['cached_at'] ?? '').toString())?.toLocal();
      if (cachedAt == null) {
        return null;
      }
      if (now().difference(cachedAt) > maxAge) {
        return null;
      }
      return _parseResult(map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> write({
    required String userId,
    required String fingerprint,
    required ConflictCheckResult result,
    DateTime Function() now = DateTime.now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'fingerprint': fingerprint,
      'cached_at': now().toIso8601String(),
      'is_vip': result.isVip,
      'checked_count': result.checkedCount,
      'skipped_count': result.skippedCount,
      'skipped_names': result.skippedNames,
      'conflicts': [
        for (final c in result.conflicts) _conflictToJson(c),
      ],
      'conflicts_basic': [
        for (final c in result.conflictsBasic) _basicToJson(c),
      ],
    };
    await prefs.setString(_payloadKey(userId), jsonEncode(payload));
  }

  static Future<void> clear(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_payloadKey(userId));
  }

  static ConflictCheckResult _parseResult(Map<String, dynamic> map) {
    final full = map['conflicts'];
    final basic = map['conflicts_basic'];
    final skippedRaw = map['skipped_names'];
    return ConflictCheckResult(
      isVip: map['is_vip'] == true,
      checkedCount: map['checked_count'] is int
          ? map['checked_count'] as int
          : int.tryParse('${map['checked_count']}') ?? 0,
      skippedCount: map['skipped_count'] is int
          ? map['skipped_count'] as int
          : int.tryParse('${map['skipped_count']}') ?? 0,
      skippedNames: skippedRaw is List
          ? skippedRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : const [],
      conflicts: full is List
          ? full
              .whereType<Map>()
              .map((e) => IngredientConflict.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      conflictsBasic: basic is List
          ? basic
              .whereType<Map>()
              .map((e) => IngredientConflictBasic.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
    );
  }

  static Map<String, dynamic> _conflictToJson(IngredientConflict c) => {
        'severity': c.severity,
        'message': c.message,
        'product_a': c.productA,
        'product_b': c.productB,
        'conflicting_with': c.conflictingWith,
        'family_a': c.familyA,
        'family_b': c.familyB,
        'reason': c.reason,
        'same_product': c.sameProduct,
        'guidance': c.guidance,
        'footer': c.footer,
        'am_item': c.amItem,
        'pm_item': c.pmItem,
        'reviewed_by_expert': c.reviewedByExpert,
        'rule_id': c.ruleId,
        'slot_a': c.slotA,
        'slot_b': c.slotB,
        'already_separated': c.alreadySeparated,
      };

  static Map<String, dynamic> _basicToJson(IngredientConflictBasic c) => {
        'rule_id': c.ruleId,
        'severity': c.severity,
        'product_a': c.productA,
        'product_b': c.productB,
        'slot_a': c.slotA,
        'slot_b': c.slotB,
        'basic_message': c.basicMessage,
        'footer': c.footer,
      };
}
