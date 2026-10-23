import 'ingredient_conflict.dart';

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

  /// Legacy fields from older scans — never show as a "safe" pick.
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
    this.ingredientConflicts = const [],
    this.ingredientsSource = 'label',
    this.ingredientsSourceLabel = '',
    this.detectedProductName = '',
    this.detectedBrand = '',
  });

  final int scanId;
  final double compatibilityScore;
  final int safetyScore;
  final bool skinTypeCompatibility;
  final List<HarmfulIngredient> harmfulIngredients;
  final String medicalVerdict;
  final List<RecommendedAlternative> recommendedAlternatives;
  final String naturalTip;
  final bool fromCache;
  final List<IngredientConflict> ingredientConflicts;
  /// label | open_beauty_facts | web_search | local_catalog
  final String ingredientsSource;
  final String ingredientsSourceLabel;
  final String detectedProductName;
  final String detectedBrand;

  bool get ingredientsFromLookup =>
      ingredientsSource.isNotEmpty && ingredientsSource != 'label';

  bool get isSafe =>
      safetyScore >= 7 &&
      skinTypeCompatibility &&
      harmfulIngredients.isEmpty;

  factory ScanAnalysisResult.fromJson(Map<String, dynamic> json) {
    final harmful = json['harmful_ingredients'];
    final alternatives = json['recommended_alternatives'];
    final conflicts = json['ingredient_conflicts'];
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
      recommendedAlternatives: alternatives is List
          ? alternatives
              .whereType<Map<String, dynamic>>()
              .map(RecommendedAlternative.fromJson)
              .toList()
          : const [],
      naturalTip: (json['natural_tip'] ?? '').toString().trim(),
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
    );
  }
}
