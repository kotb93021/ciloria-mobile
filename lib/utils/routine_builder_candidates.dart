import '../data/api_service.dart';
import '../models/scan_history_item.dart';
import 'routine_builder_catalog.dart';

/// Product row shown in a builder category section.
///
/// PROMPT 55B — every scanned product is listed (red ones too). [passed] is
/// the single pass rule (`scan_check.dart`); [hasVerdict] is false for
/// identity-only / partial / unverified scans, which are muted and cannot be
/// picked until she photographs the ingredients.
class RoutineBuilderProduct {
  const RoutineBuilderProduct({
    required this.scanId,
    required this.label,
    required this.category,
    this.safetyScore,
    this.passed = true,
    this.hasVerdict = true,
    bool? selectable,
    this.serverFacts = false,
  }) : selectableOverride = selectable;

  final int scanId;
  final String label;
  final String category;

  /// 0–10 check score; null when the server omitted it.
  final int? safetyScore;

  /// Passed her check (green marker). False = a concerning ingredient (red).
  final bool passed;

  /// False when the scan has no verdict (no score to show).
  final bool hasVerdict;

  /// Explicit server selectable; null => derived from [hasVerdict].
  final bool? selectableOverride;

  /// True when the server sent any of score / passed / has_verdict /
  /// selectable for this row (so history must not override it).
  final bool serverFacts;
  bool get hasServerFacts => serverFacts;

  /// Red products ARE selectable; only no-verdict rows are not.
  bool get selectable => selectableOverride ?? hasVerdict;

  RoutineBuilderProduct copyWith({
    String? category,
    int? safetyScore,
    bool? passed,
    bool? hasVerdict,
    bool? selectable,
  }) => RoutineBuilderProduct(
    scanId: scanId,
    label: label,
    category: category ?? this.category,
    safetyScore: safetyScore ?? this.safetyScore,
    passed: passed ?? this.passed,
    hasVerdict: hasVerdict ?? this.hasVerdict,
    selectable: selectable ?? selectableOverride,
    serverFacts: serverFacts,
  );
}

/// Snapshot for the owned-products builder (PROMPT 42B / 55B).
class RoutineBuilderSnapshot {
  const RoutineBuilderSnapshot({
    required this.byCategory,
    required this.unknown,
    required this.goalIds,
    required this.goalsFromFaceScan,
    required this.fromServerCandidates,
    this.lookForByCategory = const {},
  });

  final Map<String, List<RoutineBuilderProduct>> byCategory;
  final List<RoutineBuilderProduct> unknown;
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
      return withHistoryFacts(
        _fromServer(raw, languageCode: languageCode),
        history,
      );
    }
  } catch (_) {
    // Old backend / network — local fallback below.
  }
  return _fromHistory(history, faceConcerns: faceConcerns);
}

/// Fills score / passed / verdict for server rows that did not carry them
/// (an older backend) from her local history, using the same pass rule.
/// Nothing is ever dropped: red and no-verdict products stay listed.
RoutineBuilderSnapshot withHistoryFacts(
  RoutineBuilderSnapshot snap,
  List<ScanHistoryItem> history,
) {
  final byId = {for (final item in history) item.scanId: item};
  if (byId.isEmpty) return snap;
  List<RoutineBuilderProduct> enrich(List<RoutineBuilderProduct> rows) => [
    for (final p in rows) _enrichFromHistory(p, byId[p.scanId]),
  ];

  return RoutineBuilderSnapshot(
    byCategory: {
      for (final e in snap.byCategory.entries) e.key: enrich(e.value),
    },
    unknown: enrich(snap.unknown),
    goalIds: snap.goalIds,
    goalsFromFaceScan: snap.goalsFromFaceScan,
    fromServerCandidates: snap.fromServerCandidates,
    lookForByCategory: snap.lookForByCategory,
  );
}

RoutineBuilderProduct _enrichFromHistory(
  RoutineBuilderProduct p,
  ScanHistoryItem? item,
) {
  if (item == null || p.hasServerFacts) return p;
  return p.copyWith(
    safetyScore: item.safetyScore,
    passed: item.isSafe,
    hasVerdict: item.hasVerdict,
    selectable: item.hasVerdict,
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

  for (final item in history) {
    final cat = toCanonicalRoutineCategory(item.resolvedCategory());
    final row = RoutineBuilderProduct(
      scanId: item.scanId,
      label: item.displayName.isNotEmpty ? item.displayName : item.productLabel,
      category: cat,
      safetyScore: item.safetyScore,
      // Single pass rule (scan_check.dart) — no verdict => not passed.
      passed: item.isSafe,
      hasVerdict: item.hasVerdict,
      selectable: item.hasVerdict,
    );
    if (cat == 'unknown' || !byCat.containsKey(cat)) {
      unknown.add(row.copyWith(category: 'unknown'));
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
    goalIds: goals,
    goalsFromFaceScan: fromFace,
    fromServerCandidates: false,
  );
}

/// Parse `/api/v1/routine/candidates` JSON (PROMPT 46 / 55B contract).
RoutineBuilderSnapshot parseRoutineCandidatesResponse(
  Map<String, dynamic> raw, {
  required String languageCode,
}) => _fromServer(raw, languageCode: languageCode);

RoutineBuilderProduct _productFromCandidateMap(
  Map e, {
  required String category,
}) {
  final label =
      (e['display_name'] ?? e['label'] ?? e['name'] ?? e['product_label'] ?? '')
          .toString()
          .trim();
  final hasVerdictRaw = e['has_verdict'];
  final passedRaw = e['passed'];
  final selectableRaw = e['selectable'];
  final scoreRaw = e['safety_score'];
  return RoutineBuilderProduct(
    scanId:
        (e['scan_id'] as num?)?.toInt() ?? (e['scanId'] as num?)?.toInt() ?? 0,
    label: label,
    category: category,
    safetyScore: scoreRaw is num ? scoreRaw.toInt() : null,
    passed: passedRaw is bool ? passedRaw : true,
    hasVerdict: hasVerdictRaw is bool ? hasVerdictRaw : true,
    selectable: selectableRaw is bool ? selectableRaw : null,
    serverFacts:
        hasVerdictRaw is bool ||
        passedRaw is bool ||
        scoreRaw is num ||
        selectableRaw is bool,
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
        unknown.addAll(rows.map((e) => e.copyWith(category: 'unknown')));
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
  final fromFace =
      raw['goals_from_face_scan'] == true ||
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
    goalIds: goals.isNotEmpty ? goals : kRoutineBuilderGeneralGoalIds,
    goalsFromFaceScan: fromFace,
    fromServerCandidates: true,
    lookForByCategory: lookFor,
  );
}
