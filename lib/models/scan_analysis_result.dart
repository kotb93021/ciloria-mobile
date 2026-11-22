import '../l10n/app_localizations.dart';
import '../utils/scan_check.dart';
import 'ingredient_conflict.dart';

export '../utils/scan_check.dart' show ScanCheckState;

class HarmfulIngredient {
  const HarmfulIngredient({
    required this.name,
    required this.reason,
  });

  final String name;
  final String reason;

  factory HarmfulIngredient.fromJson(Map<String, dynamic> json) {
    return HarmfulIngredient(
      name: (json['name'] ?? '') as String,
      reason: (json['reason'] ?? '') as String,
    );
  }
}

/// PROMPT 55A — an ingredient that matches one of her chosen triggers
/// (`personal_trigger_matches: [{code, ingredient}]`).
class PersonalTriggerMatch {
  const PersonalTriggerMatch({required this.code, required this.ingredient});

  /// fragrance | vitamin_c | retinoids | acids | essential_oils
  final String code;
  final String ingredient;

  factory PersonalTriggerMatch.fromJson(Map<String, dynamic> json) {
    return PersonalTriggerMatch(
      code: (json['code'] ?? '').toString().trim(),
      ingredient: (json['ingredient'] ?? '').toString().trim(),
    );
  }

  /// Tolerant list parser: missing / malformed => empty; entries without an
  /// ingredient name are dropped.
  static List<PersonalTriggerMatch> listFromJson(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => PersonalTriggerMatch.fromJson(Map<String, dynamic>.from(e)))
        .where((m) => m.ingredient.isNotEmpty)
        .toList();
  }

  /// True when [harmfulName] is this match (server lists matches under
  /// `harmful_ingredients` too, sometimes with a longer INCI name).
  bool matchesName(String harmfulName) {
    final a = ingredient.toLowerCase().trim();
    final b = harmfulName.toLowerCase().trim();
    if (a.isEmpty || b.isEmpty) return false;
    return a == b || b.contains(a) || a.contains(b);
  }
}

class RecommendedAlternative {
  const RecommendedAlternative({
    required this.categoryKey,
    required this.productType,
    required this.lookFor,
    required this.avoid,
    required this.texturePriceHint,
    required this.reason,
    this.productName = '',
    this.brand = '',
  });

  final String categoryKey;

  /// Generic product category (no brand / SKU names).
  final String productType;
  final List<String> lookFor;
  final List<String> avoid;
  final String texturePriceHint;
  final String reason;

  /// Legacy fields from older scans — never shown after PROMPT 26.
  final String productName;
  final String brand;

  bool get hasCriteria =>
      productType.trim().isNotEmpty ||
      lookFor.isNotEmpty ||
      avoid.isNotEmpty ||
      texturePriceHint.trim().isNotEmpty ||
      reason.trim().isNotEmpty;

  factory RecommendedAlternative.fromJson(Map<String, dynamic> json) {
    List<String> asStringList(dynamic raw) {
      if (raw is! List) {
        return const [];
      }
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return RecommendedAlternative(
      categoryKey: (json['category_key'] ?? '') as String,
      productType: (json['product_type'] ?? '').toString(),
      lookFor: asStringList(json['look_for']),
      avoid: asStringList(json['avoid']),
      texturePriceHint: (json['texture_price_hint'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
    );
  }
}

class GuidanceLookForItem {
  const GuidanceLookForItem({
    required this.ingredientType,
    required this.why,
  });

  final String ingredientType;
  final String why;

  factory GuidanceLookForItem.fromJson(Map<String, dynamic> json) {
    return GuidanceLookForItem(
      ingredientType: (json['ingredient_type'] ?? '').toString().trim(),
      why: (json['why'] ?? '').toString().trim(),
    );
  }
}

/// Deterministic educational guidance — never brands or product picks.
class ScanGuidance {
  const ScanGuidance({
    this.lookFor = const [],
    this.watchOut = const [],
    this.textureTip = '',
    this.disclaimer = '',
    this.category = 'general',
    this.why = '',
    this.scanNext = '',
  });

  final List<GuidanceLookForItem> lookFor;
  final List<String> watchOut;
  final String textureTip;
  final String disclaimer;
  final String category;

  /// Category-level why line (PROMPT 46 C3) — optional.
  final String why;

  /// Next-step scan invite (PROMPT 46 C3) — optional; API key `scan_next`.
  final String scanNext;

  bool get hasContent =>
      lookFor.isNotEmpty ||
      watchOut.isNotEmpty ||
      textureTip.trim().isNotEmpty ||
      why.trim().isNotEmpty ||
      scanNext.trim().isNotEmpty;

  /// Localized generic card when the backend omits guidance (PROMPT 39 / 46).
  factory ScanGuidance.generic(AppLocalizations l10n) {
    return ScanGuidance(
      lookFor: [
        GuidanceLookForItem(
          ingredientType: l10n.scanGuidanceGenericLookFor,
          why: l10n.scanGuidanceGenericWhy,
        ),
      ],
      watchOut: const [],
      textureTip: '',
      category: 'general',
      why: l10n.scanGuidanceGenericWhy,
      scanNext: l10n.scanGuidanceScanNext,
    );
  }

  factory ScanGuidance.fromJson(Map<String, dynamic> json) {
    final look = json['look_for'];
    final watch = json['watch_out'];
    return ScanGuidance(
      lookFor: look is List
          ? look
              .whereType<Map>()
              .map((e) => GuidanceLookForItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .where((e) => e.ingredientType.isNotEmpty)
              .toList()
          : const [],
      watchOut: watch is List
          ? watch
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      textureTip: (json['texture_tip'] ?? '').toString().trim(),
      disclaimer: (json['disclaimer'] ?? '').toString().trim(),
      category: (json['category'] ?? 'general').toString(),
      why: (json['why'] ?? '').toString().trim(),
      scanNext: (json['scan_next'] ?? json['scanNext'] ?? '')
          .toString()
          .trim(),
    );
  }
}

class ScanAnalysisResult {
  const ScanAnalysisResult({
    required this.scanId,
    required this.compatibilityScore,
    required this.safetyScore,
    required this.skinTypeCompatibility,
    required this.harmfulIngredients,
    required this.medicalVerdict,
    required this.recommendedAlternatives,
    required this.fromCache,
    this.naturalTip = '',
    this.guidance,
    this.ingredientConflicts = const [],
    this.ingredientsSource = 'label',
    this.ingredientsSourceLabel = '',
    this.detectedProductName = '',
    this.detectedBrand = '',
    this.analysisSource = 'ingredients_from_photo',
    this.confidence = 'exact',
    this.lookupNotice = '',
    this.ingredientsPartial = false,
    this.foundIngredients = const [],
    this.verification = 'verified',
    this.groundingHost = '',
    this.personalTriggerMatches = const [],
    this.personalNote = '',
    this.needsSingleProduct = false,
    this.retakeHint,
    this.categoryResolved = false,
  });

  final int scanId;
  final double compatibilityScore;
  final int safetyScore;
  final bool skinTypeCompatibility;
  final List<HarmfulIngredient> harmfulIngredients;
  final String medicalVerdict;
  /// Legacy — always ignored in UI after PROMPT 26.
  final List<RecommendedAlternative> recommendedAlternatives;
  final String naturalTip;
  /// Null when old backend omitted the field — render nothing.
  final ScanGuidance? guidance;
  final bool fromCache;
  final List<IngredientConflict> ingredientConflicts;
  /// label | open_beauty_facts | web_search | local_catalog
  final String ingredientsSource;
  final String ingredientsSourceLabel;
  final String detectedProductName;
  final String detectedBrand;
  /// PROMPT 50/50B — ingredients_from_photo | name_lookup | identity_only.
  final String analysisSource;
  /// exact | lower | none
  final String confidence;
  /// Localized honesty notice when name_lookup / identity / partial.
  final String lookupNotice;
  /// PROMPT 50B — list too short for a verdict.
  final bool ingredientsPartial;
  final List<String> foundIngredients;
  /// PROMPT 50C — verified | unverified.
  final String verification;
  /// Host only when web_search grounding was used.
  final String groundingHost;
  /// PROMPT 55A — ingredients matching her chosen triggers (empty on old
  /// servers / when none). Any match makes the scan not pass.
  final List<PersonalTriggerMatch> personalTriggerMatches;

  /// PROMPT 55B — short note for her skin (`personal_note`). Empty on older
  /// servers; the report then builds the same deterministic fallback.
  final String personalNote;

  /// SCAN-1 MAIN — additive; old servers omit → false/null-safe.
  final bool needsSingleProduct;
  final String? retakeHint;
  final bool categoryResolved;

  bool get ingredientsFromLookup =>
      analysisSource == 'name_lookup' ||
      (ingredientsSource.isNotEmpty &&
          ingredientsSource != 'label' &&
          ingredientsSource != 'none');

  bool get isIdentityOnly => analysisSource == 'identity_only';

  bool get isUnverified => verification == 'unverified' && !isIdentityOnly;

  /// No pass-style score/verdict (identity_only, partial, or unverified).
  bool get hidesScore =>
      isIdentityOnly || ingredientsPartial || isUnverified;
  ScanCheckState get checkState => scanCheckState(
        noVerdict: hidesScore,
        safetyScore: safetyScore,
        skinOk: skinTypeCompatibility,
        flaggedCount: scanFlaggedCount(
          harmfulCount: harmfulIngredients.length,
          personalTriggerMatchCount: personalTriggerMatches.length,
        ),
      );

  /// Passed her check — see [passesScanCheck].
  bool get isSafe => passesScanCheck(checkState);

  ScanAnalysisResult withGuidance(ScanGuidance guidance) {
    return ScanAnalysisResult(
      scanId: scanId,
      compatibilityScore: compatibilityScore,
      safetyScore: safetyScore,
      skinTypeCompatibility: skinTypeCompatibility,
      harmfulIngredients: harmfulIngredients,
      medicalVerdict: medicalVerdict,
      recommendedAlternatives: recommendedAlternatives,
      fromCache: fromCache,
      naturalTip: naturalTip,
      guidance: guidance,
      ingredientConflicts: ingredientConflicts,
      ingredientsSource: ingredientsSource,
      ingredientsSourceLabel: ingredientsSourceLabel,
      detectedProductName: detectedProductName,
      detectedBrand: detectedBrand,
      analysisSource: analysisSource,
      confidence: confidence,
      lookupNotice: lookupNotice,
      ingredientsPartial: ingredientsPartial,
      foundIngredients: foundIngredients,
      verification: verification,
      groundingHost: groundingHost,
      personalTriggerMatches: personalTriggerMatches,
      personalNote: personalNote,
      needsSingleProduct: needsSingleProduct,
      retakeHint: retakeHint,
      categoryResolved: categoryResolved,
    );
  }

  factory ScanAnalysisResult.fromJson(Map<String, dynamic> json) {
    final harmful = json['harmful_ingredients'];
    final conflicts = json['ingredient_conflicts'];
    final rawGuidance = json['guidance'];
    // Legacy `recommended_alternatives` intentionally ignored (PROMPT 26).
    ScanGuidance? guidance;
    if (rawGuidance is Map) {
      guidance = ScanGuidance.fromJson(Map<String, dynamic>.from(rawGuidance));
      if (!guidance.hasContent) {
        guidance = null;
      }
    }
    return ScanAnalysisResult(
      scanId: json['scan_id'] as int,
      compatibilityScore: (json['compatibility_score'] as num).toDouble(),
      safetyScore: json['safety_score'] as int,
      skinTypeCompatibility: json['skin_type_compatibility'] as bool,
      harmfulIngredients: harmful is List
          ? harmful
              .whereType<Map<String, dynamic>>()
              .map(HarmfulIngredient.fromJson)
              .toList()
          : const [],
      medicalVerdict: (json['medical_verdict'] ?? '') as String,
      // PROMPT 26: never surface legacy alternatives even if present.
      recommendedAlternatives: const [],
      naturalTip: (json['natural_tip'] ?? '').toString().trim(),
      guidance: guidance,
      fromCache: json['from_cache'] as bool? ?? false,
      ingredientConflicts: conflicts is List
          ? conflicts
              .whereType<Map<String, dynamic>>()
              .map(IngredientConflict.fromJson)
              .toList()
          : const [],
      ingredientsSource:
          (json['ingredients_source'] ?? 'label').toString(),
      ingredientsSourceLabel:
          (json['ingredients_source_label'] ?? '').toString(),
      detectedProductName:
          (json['detected_product_name'] ?? '').toString(),
      detectedBrand: (json['detected_brand'] ?? '').toString(),
      analysisSource: (json['analysis_source'] ?? 'ingredients_from_photo')
          .toString(),
      confidence: (json['confidence'] ?? 'exact').toString(),
      lookupNotice: (json['lookup_notice'] ?? '').toString().trim(),
      ingredientsPartial: json['ingredients_partial'] == true,
      foundIngredients: () {
        final raw = json['found_ingredients'];
        if (raw is! List) {
          return const <String>[];
        }
        return raw
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
      }(),
      verification: (json['verification'] ?? 'verified').toString(),
      groundingHost: (json['grounding_host'] ?? '').toString().trim(),
      personalTriggerMatches: PersonalTriggerMatch.listFromJson(
        json['personal_trigger_matches'],
      ),
      personalNote: (json['personal_note'] ?? '').toString().trim(),
      needsSingleProduct: json['needs_single_product'] == true,
      retakeHint: () {
        final raw = json['retake_hint'];
        if (raw == null) return null;
        final s = raw.toString().trim();
        return s.isEmpty ? null : s;
      }(),
      categoryResolved: json['category_resolved'] == true,
    );
  }
}
