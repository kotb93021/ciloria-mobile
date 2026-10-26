import 'package:flutter/foundation.dart';

import '../data/api_service.dart';
import '../data/conflicts_cache.dart';
import '../models/ingredient_conflict.dart';
import '../models/irritation_models.dart';
import '../models/scan_history_item.dart';
import '../utils/routine_product_maps.dart';
import '../utils/routine_safety_status.dart';

/// Loads / caches usage tips for the Routine Safety hub.
class RoutineSafetyProvider extends ChangeNotifier {
  RoutineSafetyProvider({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  String? _userId;
  String _fingerprint = '';
  List<MappedRoutineProduct> _maps = const [];
  ConflictCheckResult _result = const ConflictCheckResult();
  bool _loading = false;
  String? _error;
  bool _loaded = false;

  List<MappedRoutineProduct> get maps => _maps;
  ConflictCheckResult get result => _result;
  bool get loading => _loading;
  String? get error => _error;
  bool get loaded => _loaded;
  int get knownProductCount => _knownCount;
  int _knownCount = 0;

  RoutineSafetyChipState chipState({
    required bool hasIrritationFinding,
  }) {
    return deriveRoutineSafetyChipState(
      knownProductCount: _knownCount,
      actionableTipCount: _result.actionableTipCount,
      hasIrritationFinding: hasIrritationFinding,
    );
  }

  Future<void> bindUser(String? userId) async {
    if (userId == null || userId.isEmpty) {
      _userId = null;
      _fingerprint = '';
      _maps = const [];
      _result = const ConflictCheckResult();
      _knownCount = 0;
      _loaded = true;
      _error = null;
      notifyListeners();
      return;
    }
    _userId = userId;
    notifyListeners();
  }

  /// Rebuild maps and refresh tips when fingerprint changes, after a scan,
  /// or when cache is older than 6h.
  Future<void> syncMapsAndTips({
    required String? token,
    required List<String> morningSteps,
    required List<String> eveningSteps,
    required List<String> shelfProducts,
    required List<ScanHistoryItem> scanHistory,
    required String languageCode,
    bool forceNetwork = false,
    bool isVipClientHint = false,
  }) async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    _maps = buildRoutineProductMaps(
      morningSteps: morningSteps,
      eveningSteps: eveningSteps,
      shelfProducts: shelfProducts,
      scanHistory: scanHistory,
    );
    _knownCount = knownProductNames(
      shelfProducts: shelfProducts,
      maps: _maps,
    ).length;
    final fp = routineProductMapsFingerprint(_maps);
    final fingerprintChanged = fp != _fingerprint;
    _fingerprint = fp;

    if (_maps.length < 2 || token == null || token.isEmpty) {
      _result = const ConflictCheckResult();
      _loaded = true;
      _error = null;
      notifyListeners();
      return;
    }

    if (!forceNetwork && !fingerprintChanged) {
      final cached = await ConflictsCache.readIfFresh(
        userId: userId,
        fingerprint: fp,
      );
      if (cached != null) {
        _result = cached;
        _loaded = true;
        _error = null;
        notifyListeners();
        return;
      }
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final products = [
        for (final p in _maps) p.toApiProduct(),
      ];
      final fetched = await _api.checkIngredientConflicts(
        token: token,
        products: products,
        languageCode: languageCode,
      );
      // Prefer server is_vip; fall back to client hint when absent.
      _result = ConflictCheckResult(
        conflicts: fetched.conflicts,
        conflictsBasic: fetched.conflictsBasic,
        isVip: fetched.isVip || isVipClientHint,
      );
      await ConflictsCache.write(
        userId: userId,
        fingerprint: fp,
        result: _result,
      );
    } catch (e) {
      _error = e.toString();
      // Keep prior result on failure.
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  /// Call after a successful product scan so the next home sync refetches.
  Future<void> invalidateAfterScan() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }
    await ConflictsCache.clear(userId);
    _fingerprint = '';
    notifyListeners();
  }

  /// Tip rows that mention [productName] (for irritation cross-link).
  bool tipMentionsProduct(String productName) {
    final key = productName.trim().toLowerCase();
    if (key.isEmpty) {
      return false;
    }
    for (final c in _result.conflicts) {
      if (c.productA.toLowerCase().contains(key) ||
          c.productB.toLowerCase().contains(key) ||
          key.contains(c.productA.toLowerCase()) ||
          key.contains(c.productB.toLowerCase())) {
        return true;
      }
    }
    for (final c in _result.conflictsBasic) {
      if (c.productA.toLowerCase().contains(key) ||
          c.productB.toLowerCase().contains(key) ||
          key.contains(c.productA.toLowerCase()) ||
          key.contains(c.productB.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  bool tipMentionsFinding(IrritationFinding? finding) {
    if (finding == null) {
      return false;
    }
    if (!finding.isIngredient) {
      return tipMentionsProduct(finding.displayName);
    }
    for (final name in finding.relatedProductNames) {
      if (tipMentionsProduct(name)) {
        return true;
      }
    }
    return tipMentionsProduct(finding.displayName);
  }

  /// Test helper — inject a tip payload without hitting the network.
  @visibleForTesting
  void setResultForTest(ConflictCheckResult result, {int knownCount = 2}) {
    _result = result;
    _knownCount = knownCount;
    _loaded = true;
    notifyListeners();
  }

  void reset() {
    _userId = null;
    _fingerprint = '';
    _maps = const [];
    _result = const ConflictCheckResult();
    _knownCount = 0;
    _loading = false;
    _error = null;
    _loaded = false;
    notifyListeners();
  }
}
