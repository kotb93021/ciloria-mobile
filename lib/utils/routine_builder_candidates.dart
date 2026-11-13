import '../data/api_service.dart';
import '../models/scan_history_item.dart';
import 'routine_builder_catalog.dart';

/// Product row shown in a builder category section.
class RoutineBuilderProduct {
  const RoutineBuilderProduct({
    required this.scanId,
    required this.label,
    required this.category,
  });

  final int scanId;
  final String label;
  final String category;
}

/// Snapshot for the owned-products builder (PROMPT 42B).
class RoutineBuilderSnapshot {
  const RoutineBuilderSnapshot({
    required this.byCategory,
    required this.unknown,
    required this.excludedCount,
    required this.goalIds,
    required this.goalsFromFaceScan,
    required this.fromServerCandidates,
    this.lookForByCategory = const {},
  });

  final Map<String, List<RoutineBuilderProduct>> byCategory;
  final List<RoutineBuilderProduct> unknown;
  final int excludedCount;
  final List<String> goalIds;
  final bool goalsFromFaceScan;
  final bool fromServerCandidates;
  final Map<String, String> lookForByCategory;
}

/// Prefer 42A candidates endpoint; fall back to local scan-history grouping.
Future<RoutineBuilderSnapshot> loadRoutineBuilderSnapshot({
  required ApiService api,
  required String token,
  required List<ScanHistoryItem> history,
  required List<String> faceConcerns,
  String languageCode = 'en',
}) async {
  try {
    final raw = await api.fetchRoutineFromProductsCandidates(
      token: token,
      languageCode: languageCode,
    );
    if (raw != null) {
      return withoutFailedChecks(
        _fromServer(raw, languageCode: languageCode),
        history,
      );
    }
  } catch (_) {
    // Old backend / network — local fallback below.
  }
  return _fromHistory(history, faceConcerns: faceConcerns);
}

/// Drops any candidate her local history marks as not passing the check
/// (same rule as the server; guards a stale or older backend).
RoutineBuilderSnapshot withoutFailedChecks(
  RoutineBuilderSnapshot snap,
  List<ScanHistoryItem> history,
) {
  final failed = <int>{
    for (final item in history)
      if (!item.isSafe) item.scanId,
  };
  if (failed.isEmpty) return snap;
  var dropped = 0;
  List<RoutineBuilderProduct> keep(List<RoutineBuilderProduct> rows) {
    final out = rows.where((p) => !failed.contains(p.scanId)).toList();
    dropped += rows.length - out.length;
    return out;
  }

  final byCat = {
    for (final e in snap.byCategory.entries) e.key: keep(e.value),
  };
  final unknown = keep(snap.unknown);
  return RoutineBuilderSnapshot(
    byCategory: byCat,
    unknown: unknown,
    excludedCount: snap.excludedCount + dropped,
    goalIds: snap.goalIds,
    goalsFromFaceScan: snap.goalsFromFaceScan,
    fromServerCandidates: snap.fromServerCandidates,
    lookForByCategory: snap.lookForByCategory,
  );
}

RoutineBuilderSnapshot _fromHistory(
  List<ScanHistoryItem> history, {
  required List<String> faceConcerns,
}) {
  final byCat = <String, List<RoutineBuilderProduct>>{
    for (final k in kRoutineBuilderCategoryKeys) k: <RoutineBuilderProduct>[],
  };
  final unknown = <RoutineBuilderProduct>[];
  var excluded = 0;

  for (final item in history) {
    if (!item.isSafe) {
      excluded++;
      continue;
    }
    final cat = toCanonicalRoutineCategory(item.resolvedCategory());
    final row = RoutineBuilderProduct(
      scanId: item.scanId,
      label: item.displayName.isNotEmpty ? item.displayName : item.productLabel,
      category: cat,
    );
    if (cat == 'unknown' || !byCat.containsKey(cat)) {
      unknown.add(row.copyWithCategory('unknown'));
    } else {
      byCat[cat]!.add(row);
    }
  }

  final goals = <String>[];
  final seen = <String>{};
  for (final c in faceConcerns) {
    final id = mapConcernToGoalId(c);
    if (id == null || seen.contains(id)) continue;
    seen.add(id);
    goals.add(id);
    if (goals.length >= kRoutineBuilderMaxGoals) break;
  }
  final fromFace = goals.isNotEmpty;
  if (!fromFace) {
    goals.addAll(kRoutineBuilderGeneralGoalIds.take(6));
  }

  // Empty-category hints come from l10n in the widget (never English here).
  return RoutineBuilderSnapshot(
    byCategory: byCat,
    unknown: unknown,
    excludedCount: excluded,
    goalIds: goals,
    goalsFromFaceScan: fromFace,
    fromServerCandidates: false,
  );
}

/// Parse `/api/v1/routine/candidates` JSON (PROMPT 46 contract).
RoutineBuilderSnapshot parseRoutineCandidatesResponse(
  Map<String, dynamic> raw, {
  required String languageCode,
}) =>
    _fromServer(raw, languageCode: languageCode);

RoutineBuilderProduct _productFromCandidateMap(
  Map e, {
  required String category,
}) {
  final label = (e['display_name'] ??
          e['label'] ??
          e['name'] ??
          e['product_label'] ??
          '')
      .toString()
      .trim();
  return RoutineBuilderProduct(
    scanId: (e['scan_id'] as num?)?.toInt() ??
        (e['scanId'] as num?)?.toInt() ??
        0,
    label: label,
    category: category,
  );
}

RoutineBuilderSnapshot _fromServer(
  Map<String, dynamic> raw, {
  required String languageCode,
}) {
  final byCat = <String, List<RoutineBuilderProduct>>{
    for (final k in kRoutineBuilderCategoryKeys) k: <RoutineBuilderProduct>[],
  };
  final unknown = <RoutineBuilderProduct>[];
  final categories = raw['categories'] ?? raw['by_category'];
  if (categories is Map) {
    categories.forEach((key, value) {
      final k = toCanonicalRoutineCategory(key.toString());
      if (value is! List) return;
      final rows = value
          .whereType<Map>()
          .map((e) => _productFromCandidateMap(e, category: k))
          .where((e) => e.scanId > 0 && e.label.isNotEmpty);
      if (k == 'unknown' || !byCat.containsKey(k)) {
        unknown.addAll(rows.map((e) => e.copyWithCategory('unknown')));
      } else {
        byCat[k]!.addAll(rows);
      }
    });
  }
  // PROMPT 46 — server may place unknowns under `unknown_category`.
  final unknownRaw = raw['unknown_category'] ?? raw['unknown'];
  if (unknownRaw is List) {
    unknown.addAll(
      unknownRaw
          .whereType<Map>()
          .map((e) => _productFromCandidateMap(e, category: 'unknown'))
          .where((e) => e.scanId > 0 && e.label.isNotEmpty),
    );
  }

  final goalsRaw = raw['goals'] ?? raw['goal_ids'] ?? [];
  final goals = <String>[];
  if (goalsRaw is List) {
    for (final g in goalsRaw) {
      final id = g is Map
          ? (g['id'] ?? g['key'] ?? '').toString()
          : g.toString();
      if (id.isEmpty) continue;
      goals.add(id);
      if (goals.length >= 8) break;
    }
  }
  final fromFace = raw['goals_from_face_scan'] == true ||
      raw['goalsFromFaceScan'] == true ||
      (goals.isNotEmpty && raw['source']?.toString() == 'face_scan');

  // Only server look_for (already in `language`); l10n fills the rest.
  final lookFor = <String, String>{};
  final lookRaw = raw['look_for'] ?? raw['lookFor'];
  if (lookRaw is Map) {
    lookRaw.forEach((k, v) {
      final text = v.toString().trim();
      if (text.isNotEmpty) lookFor[k.toString()] = text;
    });
  }

  return RoutineBuilderSnapshot(
    byCategory: byCat,
    unknown: unknown,
    excludedCount: (raw['excluded_count'] as num?)?.toInt() ??
        (raw['excludedCount'] as num?)?.toInt() ??
        0,
    goalIds: goals.isNotEmpty ? goals : kRoutineBuilderGeneralGoalIds,
    goalsFromFaceScan: fromFace,
    fromServerCandidates: true,
    lookForByCategory: lookFor,
  );
}

extension on RoutineBuilderProduct {
  RoutineBuilderProduct copyWithCategory(String category) =>
      RoutineBuilderProduct(scanId: scanId, label: label, category: category);
}
