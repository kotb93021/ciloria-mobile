import 'package:flutter/foundation.dart';

import '../data/irritation_storage.dart';
import '../models/face_scan_result.dart';
import '../models/irritation_models.dart';
import '../models/scan_history_item.dart';
import '../utils/irritation_engine.dart';
import '../utils/irritation_helpers.dart';

class IrritationProvider extends ChangeNotifier {
  String? _userId;
  List<IrritationFinding> _findings = const [];
  List<String> _suspects = const [];
  bool _loaded = false;

  List<IrritationFinding> get findings => _findings;
  List<String> get suspectIngredients => _suspects;
  bool get hasNotice => _findings.isNotEmpty;
  bool get loaded => _loaded;

  /// Top finding for the quiet home card (prefer shared ingredient).
  IrritationFinding? get topFinding =>
      _findings.isEmpty ? null : _findings.first;

  Future<void> load(String? userId) async {
    if (userId == null || userId.isEmpty) {
      _userId = null;
      _findings = const [];
      _suspects = const [];
      _loaded = true;
      notifyListeners();
      return;
    }
    _userId = userId;
    _findings = await IrritationStorage.readCachedFindings(userId);
    _suspects = await IrritationStorage.readSuspectIngredients(userId);
    _loaded = true;
    notifyListeners();
    // Refresh correlation in background.
    await refresh();
  }

  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }
    _findings = await IrritationEngine.recompute(userId);
    _suspects = await IrritationStorage.readSuspectIngredients(userId);
    notifyListeners();
  }

  Future<void> logChecklistProductUse({
    required String slot,
    required int stepIndex,
    required String stepLabel,
    ChecklistStepProduct? product,
    List<String> shelfProducts = const [],
    List<ScanHistoryItem> scanHistory = const [],
  }) async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    var resolved = product;
    resolved ??= matchStepProduct(
      stepLabel: stepLabel,
      shelfProducts: shelfProducts,
      scanHistory: scanHistory,
    );

    if (resolved == null ||
        !resolved.linkage.eligibleForCorrelation) {
      // Step-label-only (or other weak link): keep a coverage breadcrumb
      // but never feed correlation / findings.
      final label = stepLabel.trim();
      if (label.isEmpty) {
        return;
      }
      await IrritationStorage.logProductUse(
        userId: userId,
        productKey: productKeyFromName(label),
        productName: label,
        slot: slot,
        stepIndex: stepIndex,
        stepLabel: stepLabel,
        ingredientsText: '',
        linkage: ProductLinkage.stepText,
      );
      notifyListeners();
      return;
    }

    await IrritationStorage.logProductUse(
      userId: userId,
      productKey: resolved.productKey,
      productName: resolved.productName,
      slot: slot,
      stepIndex: stepIndex,
      stepLabel: stepLabel,
      ingredientsText: resolved.ingredientsText,
      linkage: resolved.linkage,
    );
    await refresh();
  }

  /// True when ≥50% of shelf products lack a scanned INCI (or no shelf yet).
  bool scanAccuracyTipVisible({
    required List<String> shelfProducts,
    required List<ScanHistoryItem> scanHistory,
  }) {
    return shouldShowScanAccuracyTip(
      shelfProducts: shelfProducts,
      scanHistory: scanHistory,
    );
  }

  Future<void> recordComfort({
    required String slot,
    required bool irritated,
  }) async {
    final userId = _userId;
    if (userId == null) {
      return;
    }
    await IrritationStorage.saveComfortReport(
      userId: userId,
      slot: slot,
      irritated: irritated,
    );
    if (irritated) {
      await IrritationStorage.addSignal(
        userId: userId,
        kind: IrritationSignalKind.comfort,
        weight: 1,
        note: 'comfort_$slot',
      );
      await refresh();
    }
  }

  /// Manual "my skin is irritated now" from the Routine Safety hub (local only).
  Future<IrritationSignal?> recordManualIrritation({String note = ''}) async {
    final userId = _userId;
    if (userId == null) {
      return null;
    }
    final signal = await IrritationStorage.addSignal(
      userId: userId,
      kind: IrritationSignalKind.manual,
      weight: 1,
      note: note.isEmpty ? 'manual_hub' : note,
    );
    await refresh();
    return signal;
  }

  Future<void> evaluateFaceScan({
    required FaceScanResult latest,
    required List<FaceScanResult> history,
  }) async {
    final userId = _userId;
    if (userId == null) {
      return;
    }
    final prior = history
        .where((s) => s.faceScanId != latest.faceScanId)
        .toList();
    if (!faceScanSuggestsIrritation(latest: latest, priorScans: prior)) {
      return;
    }
    await IrritationStorage.addSignal(
      userId: userId,
      kind: IrritationSignalKind.faceScan,
      weight: 2,
      note:
          'face_overall_${latest.overallScore}_acne_${latest.acneScore}',
    );
    await refresh();
  }

  Future<void> removeSuspect(String name) async {
    final userId = _userId;
    if (userId == null) {
      return;
    }
    await IrritationStorage.removeSuspectIngredient(userId, name);
    _suspects = await IrritationStorage.readSuspectIngredients(userId);
    notifyListeners();
  }

  /// Soft match: does this product's INCI contain any personal suspect?
  List<String> suspectsInIngredients(String ingredientsText) {
    if (_suspects.isEmpty || ingredientsText.trim().isEmpty) {
      return const [];
    }
    final hay = ingredientsText.toLowerCase();
    return _suspects
        .where((s) => s.length >= 3 && hay.contains(s.toLowerCase()))
        .toList();
  }

  void reset() {
    _userId = null;
    _findings = const [];
    _suspects = const [];
    _loaded = false;
    notifyListeners();
  }
}
