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
  final ar = languageCode.toLowerCase().startsWith('ar');
  try {
    final raw = await api.fetchRoutineFromProductsCandidates(
      token: token,
      languageCode: languageCode,
    );
    if (raw != null) {
      return _fromServer(raw, languageCode: languageCode);
    }
  } catch (_) {
    // Old backend / network — local fallback below.
  }
  return _fromHistory(
    history,
    faceConcerns: faceConcerns,
    isArabic: ar,
  );
}

RoutineBuilderSnapshot _fromHistory(
  List<ScanHistoryItem> history, {
  required List<String> faceConcerns,
  required bool isArabic,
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
    final cat = item.resolvedCategory();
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

  final lookFor = <String, String>{
    for (final k in kRoutineBuilderCategoryKeys)
      k: lookForHintForCategory(k, isArabic: isArabic),
  };

  return RoutineBuilderSnapshot(
    byCategory: byCat,
    unknown: unknown,
    excludedCount: excluded,
    goalIds: goals,
    goalsFromFaceScan: fromFace,
    fromServerCandidates: false,
    lookForByCategory: lookFor,
  );
}

RoutineBuilderSnapshot _fromServer(
  Map<String, dynamic> raw, {
  required String languageCode,
}) {
  final ar = languageCode.toLowerCase().startsWith('ar');
  final byCat = <String, List<RoutineBuilderProduct>>{
    for (final k in kRoutineBuilderCategoryKeys) k: <RoutineBuilderProduct>[],
  };
  final unknown = <RoutineBuilderProduct>[];
  final categories = raw['categories'] ?? raw['by_category'];
  if (categories is Map) {
    categories.forEach((key, value) {
      final k = key.toString();
      if (value is! List) return;
      final rows = value.whereType<Map>().map((e) {
        return RoutineBuilderProduct(
          scanId: (e['scan_id'] as num?)?.toInt() ??
              (e['scanId'] as num?)?.toInt() ??
              0,
          label: (e['label'] ?? e['name'] ?? e['product_label'] ?? '').toString(),
          category: k,
        );
      }).where((e) => e.scanId > 0 && e.label.isNotEmpty);
      if (k == 'unknown') {
        unknown.addAll(rows);
      } else if (byCat.containsKey(k)) {
        byCat[k]!.addAll(rows);
      }
    });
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

  final lookFor = <String, String>{
    for (final k in kRoutineBuilderCategoryKeys)
      k: lookForHintForCategory(k, isArabic: ar),
  };
  final lookRaw = raw['look_for'] ?? raw['lookFor'];
  if (lookRaw is Map) {
    lookRaw.forEach((k, v) {
      lookFor[k.toString()] = v.toString();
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
