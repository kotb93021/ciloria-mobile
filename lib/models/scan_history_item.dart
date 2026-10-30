import 'ingredient_conflict.dart';
import 'scan_analysis_result.dart';

class ScanHistoryItem {
  const ScanHistoryItem({
    required this.scanId,
    required this.productLabel,
    required this.ingredientsText,
    required this.skinType,
    required this.compatibilityScore,
    required this.safetyScore,
    required this.skinTypeCompatibility,
    required this.harmfulIngredients,
    required this.medicalVerdict,
    required this.recommendedAlternatives,
    required this.scanDate,
    this.naturalTip = '',
    this.guidance,
    this.ingredientConflicts = const [],
  });

  final int scanId;
  final String productLabel;
  final String ingredientsText;
  final String skinType;
  final double compatibilityScore;
  final int safetyScore;
  final bool skinTypeCompatibility;
  final List<HarmfulIngredient> harmfulIngredients;
  final String medicalVerdict;
  final List<RecommendedAlternative> recommendedAlternatives;
  final String naturalTip;
  final ScanGuidance? guidance;
  final List<IngredientConflict> ingredientConflicts;
  final DateTime scanDate;

  bool get isSafe =>
      safetyScore >= 7 &&
      skinTypeCompatibility &&
      harmfulIngredients.isEmpty;

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final harmful = json['harmful_ingredients'];
    final conflicts = json['ingredient_conflicts'];
    final rawGuidance = json['guidance'];
    ScanGuidance? guidance;
    if (rawGuidance is Map) {
      guidance = ScanGuidance.fromJson(Map<String, dynamic>.from(rawGuidance));
      if (!guidance.hasContent) {
        guidance = null;
      }
    }
    return ScanHistoryItem(
      scanId: json['scan_id'] as int,
      productLabel: _productLabelFromJson(json),
      ingredientsText: (json['ingredients_text'] ?? '') as String,
      skinType: (json['skin_type'] ?? '') as String,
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
      // PROMPT 26: hide legacy alternatives even on old saved rows.
      recommendedAlternatives: const [],
      naturalTip: (json['natural_tip'] ?? '').toString().trim(),
      guidance: guidance,
      ingredientConflicts: conflicts is List
          ? conflicts
              .whereType<Map<String, dynamic>>()
              .map(IngredientConflict.fromJson)
              .toList()
          : const [],
      scanDate: _parseScanDate(json['scan_date']),
    );
  }

  static DateTime _parseScanDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toLocal();
    }
    return DateTime.now();
  }

  static String _productLabelFromJson(Map<String, dynamic> json) {
    final label = json['product_label'];
    if (label is String && label.trim().isNotEmpty) {
      return label.trim();
    }
    final ingredients = (json['ingredients_text'] ?? '') as String;
    final first = ingredients.split('\n').first.split(',').first.trim();
    if (first.length > 52) {
      return '${first.substring(0, 49)}...';
    }
    return first.isEmpty ? 'Product' : first;
  }

  ScanAnalysisResult toAnalysisResult() {
    return ScanAnalysisResult(
      scanId: scanId,
      compatibilityScore: compatibilityScore,
      safetyScore: safetyScore,
      skinTypeCompatibility: skinTypeCompatibility,
      harmfulIngredients: harmfulIngredients,
      medicalVerdict: medicalVerdict,
      recommendedAlternatives: const [],
      naturalTip: naturalTip,
      guidance: guidance,
      fromCache: true,
      ingredientConflicts: ingredientConflicts,
    );
  }
}
