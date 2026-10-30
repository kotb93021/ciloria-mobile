import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_service.dart';
import '../data/points_offline_queue.dart';
import '../models/points_models.dart';

/// Fire-and-forget points client. Never blocks UI on network failure.
class PointsProvider extends ChangeNotifier {
  PointsProvider({ApiService? apiService}) : _api = apiService ?? ApiService();

  final ApiService _api;

  PointsBalance? _balance;
  List<PointsLedgerEvent> _ledger = const [];
  List<RewardItem> _rewards = const [];
  bool _available = false;
  bool _loading = false;
  String? _error;
  String? _userId;
  String? _token;
  String _languageCode = 'en';

  /// Process-local: last local day we attempted app_open.
  String? _appOpenSentDayKey;
  DateTime? _lastQueueFlushAt;

  /// Merged earn feedback window.
  final List<_PendingEarn> _pendingEarns = [];
  Timer? _earnMergeTimer;
  void Function(int points, String label, {bool isStreakMilestone})? onEarnFeedback;

  PointsBalance? get balance => _balance;
  List<PointsLedgerEvent> get ledger => _ledger;
  List<RewardItem> get rewards => _rewards;
  bool get isAvailable => _available;
  bool get isLoading => _loading;
  String? get errorMessage => _error;
  int get spendable => _balance?.spendableBalance ?? 0;
  int get streakCurrent => _balance?.streak.current ?? 0;

  static String localDayKey([DateTime? now]) {
    final n = now ?? DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  static int utcOffsetMinutes([DateTime? now]) =>
      (now ?? DateTime.now()).timeZoneOffset.inMinutes;

  static String appOpenIdempotencyKey(String dayKey) => 'app_open:$dayKey';

  String _cacheKey(String userId) => 'points_balance_cache_v1_$userId';

  /// Call after auth + profile are ready.
  void setLanguageCode(String languageCode) {
    final code = languageCode.trim().toLowerCase();
    _languageCode = code.startsWith('ar') ? 'ar' : 'en';
  }

  Future<void> bootstrap({
    required String token,
    required String userId,
    String languageCode = 'en',
  }) async {
    _token = token;
    _userId = userId;
    setLanguageCode(languageCode);
    await _loadCache(userId);
    // Fire-and-forget network refresh + app_open + queue flush.
    unawaited(_refreshInternal(silent: true));
    unawaited(maybeSendAppOpen());
    unawaited(flushOfflineQueue());
  }

  Future<void> onAppResumed() async {
    if (_token == null || _userId == null) return;
    // Re-check local date for app_open (do not send every resume).
    unawaited(maybeSendAppOpen());
    final now = DateTime.now();
    if (_lastQueueFlushAt == null ||
        now.difference(_lastQueueFlushAt!) >= const Duration(minutes: 1)) {
      unawaited(flushOfflineQueue());
    }
    unawaited(_refreshInternal(silent: true));
  }

  Future<void> refresh() => _refreshInternal(silent: false);

  Future<void> _refreshInternal({required bool silent}) async {
    final token = _token;
    final userId = _userId;
    if (token == null || userId == null) return;
    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }
    try {
      final json = await _api.getPointsBalance(token: token);
      final parsed = PointsBalance.fromJson(json);
      _balance = parsed;
      _available = true;
      _error = null;
      await _saveCache(userId, parsed);
      // Ledger best-effort
      try {
        final events = await _api.getPointsLedger(token: token, limit: 30);
        _ledger = events;
      } catch (_) {}
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _available = false;
        _balance = null;
      } else if (!silent) {
        _error = e.message;
      }
    } catch (_) {
      if (!silent) {
        _error = 'points_load_error';
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadRewards() async {
    final token = _token;
    if (token == null) return;
    try {
      _rewards = await _api.getRewards(
        token: token,
        languageCode: _languageCode,
      );
      _available = true;
      notifyListeners();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _available = false;
      }
    } catch (_) {}
  }

  /// Once per local day per process; silent (chip updates via refresh).
  Future<void> maybeSendAppOpen({DateTime? now}) async {
    final token = _token;
    final userId = _userId;
    if (token == null || userId == null) return;

    final dayKey = localDayKey(now);
    if (_appOpenSentDayKey == dayKey) return;
    _appOpenSentDayKey = dayKey;

    final offset = utcOffsetMinutes(now);
    final idem = appOpenIdempotencyKey(dayKey);
    try {
      final result = await _api.postPointsEvent(
        token: token,
        eventType: 'app_open',
        dayKey: dayKey,
        utcOffsetMinutes: offset,
        idempotencyKey: idem,
      );
      if (result.isDefinitiveAnswer) {
        await PointsOfflineQueue.removeByKey(
          userId: userId,
          idempotencyKey: idem,
        );
      }
      // Refresh chip without popup for app_open.
      unawaited(_refreshInternal(silent: true));
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _available = false;
        notifyListeners();
        return;
      }
      // Network / 5xx → queue
      if (e.statusCode == null ||
          e.isServerError ||
          e.statusCode == 429 ||
          (e.statusCode != null && e.statusCode! >= 500)) {
        await PointsOfflineQueue.enqueue(
          userId: userId,
          dayKey: dayKey,
          utcOffsetMinutes: offset,
          idempotencyKey: idem,
          nowLocal: now,
        );
      }
    } catch (_) {
      await PointsOfflineQueue.enqueue(
        userId: userId,
        dayKey: dayKey,
        utcOffsetMinutes: offset,
        idempotencyKey: idem,
        nowLocal: now,
      );
    }
  }

  /// @visibleForTesting — reset process-local day gate.
  @visibleForTesting
  void debugResetAppOpenDayGate() => _appOpenSentDayKey = null;

  @visibleForTesting
  String? get debugAppOpenSentDayKey => _appOpenSentDayKey;

  Future<void> flushOfflineQueue({DateTime? now}) async {
    final token = _token;
    final userId = _userId;
    if (token == null || userId == null) return;
    _lastQueueFlushAt = DateTime.now();
    final items = await PointsOfflineQueue.pruneStale(
      userId: userId,
      nowLocal: now,
    );
    for (final item in List<Map<String, dynamic>>.from(items)) {
      final idem = (item['idempotency_key'] ?? '').toString();
      if (idem.isEmpty) continue;
      try {
        final result = await _api.postPointsEvent(
          token: token,
          eventType: 'app_open',
          dayKey: (item['day_key'] ?? localDayKey(now)).toString(),
          utcOffsetMinutes: item['utc_offset_minutes'] is int
              ? item['utc_offset_minutes'] as int
              : utcOffsetMinutes(now),
          idempotencyKey: idem,
        );
        if (result.isDefinitiveAnswer) {
          await PointsOfflineQueue.removeByKey(
            userId: userId,
            idempotencyKey: idem,
          );
        }
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          _available = false;
          return;
        }
        // Keep on network/5xx
        if (e.statusCode != null &&
            e.statusCode! >= 400 &&
            e.statusCode! < 500 &&
            e.statusCode != 429) {
          // Definitive client error other than rate limit — drop
          await PointsOfflineQueue.removeByKey(
            userId: userId,
            idempotencyKey: idem,
          );
        }
      } catch (_) {
        // Keep
      }
    }
    unawaited(_refreshInternal(silent: true));
  }

  /// Handle additive `points` from routine daily-completion response.
  void handleRoutinePoints(Map<String, dynamic>? pointsJson) {
    if (pointsJson == null) return;
    final summary = RoutinePointsSummary.fromJson(pointsJson);
    if (summary.awarded && summary.points > 0) {
      _queueEarn(summary.points, 'routine', eventTypeHint: 'routine');
    }
    // Patch local balance if fields present
    if (_balance != null &&
        (summary.spendableBalance > 0 || summary.lifetimePoints > 0)) {
      // Soft update from summary counters when present
      unawaited(_refreshInternal(silent: true));
    } else {
      unawaited(_refreshInternal(silent: true));
    }
  }

  /// After profile/scan/email — refresh and diff lifetime for feedback.
  Future<void> refreshAndAnnounceDelta({
    required String label,
    String? eventTypeHint,
  }) async {
    final before = _balance?.lifetimePoints ?? 0;
    await _refreshInternal(silent: true);
    final after = _balance?.lifetimePoints ?? before;
    final delta = after - before;
    if (delta > 0) {
      _queueEarn(delta, label, eventTypeHint: eventTypeHint);
    }
  }

  void _queueEarn(int points, String label, {String? eventTypeHint}) {
    final isStreak = eventTypeHint != null && eventTypeHint.startsWith('streak_');
    _pendingEarns.add(_PendingEarn(points, label, isStreakMilestone: isStreak));
    _earnMergeTimer?.cancel();
    _earnMergeTimer = Timer(const Duration(milliseconds: 1500), _flushEarnFeedback);
  }

  void _flushEarnFeedback() {
    if (_pendingEarns.isEmpty) return;
    final streak = _pendingEarns.where((e) => e.isStreakMilestone).toList();
    final normal = _pendingEarns.where((e) => !e.isStreakMilestone).toList();
    _pendingEarns.clear();
    if (normal.isNotEmpty) {
      final total = normal.fold<int>(0, (a, b) => a + b.points);
      final label = normal.length == 1 ? normal.first.label : 'points';
      onEarnFeedback?.call(total, label, isStreakMilestone: false);
    }
    for (final s in streak) {
      onEarnFeedback?.call(s.points, s.label, isStreakMilestone: true);
    }
  }

  Future<void> clearForLogout() async {
    _earnMergeTimer?.cancel();
    _pendingEarns.clear();
    _balance = null;
    _ledger = const [];
    _rewards = const [];
    _available = false;
    _loading = false;
    _error = null;
    _appOpenSentDayKey = null;
    _lastQueueFlushAt = null;
    final uid = _userId;
    _token = null;
    _userId = null;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey(uid));
      await PointsOfflineQueue.clear(uid);
    }
    await PointsOfflineQueue.clearAll();
    notifyListeners();
  }

  Future<void> _loadCache(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(userId));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _balance = PointsBalance.fromJson(decoded);
        _available = true;
        notifyListeners();
      } else if (decoded is Map) {
        _balance = PointsBalance.fromJson(Map<String, dynamic>.from(decoded));
        _available = true;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveCache(String userId, PointsBalance balance) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey(userId),
        jsonEncode(balance.toCacheJson()),
      );
    } catch (_) {}
  }
}

class _PendingEarn {
  _PendingEarn(this.points, this.label, {this.isStreakMilestone = false});
  final int points;
  final String label;
  final bool isStreakMilestone;
}
