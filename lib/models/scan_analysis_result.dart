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
    required this.productName,
    required this.brand,
    required this.reason,
  });

  final String categoryKey;
  final String productName;
  final String brand;
  final String reason;

  factory RecommendedAlternative.fromJson(Map<String, dynamic> json) {
    return RecommendedAlternative(
      categoryKey: (json['category_key'] ?? '') as String,
      productName: (json['product_name'] ?? '') as String,
      brand: (json['brand'] ?? '') as String,
      reason: (json['reason'] ?? '') as String,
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
