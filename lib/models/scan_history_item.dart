import '../l10n/app_localizations.dart';
import '../utils/scan_check.dart';
import '../utils/scan_product_title.dart';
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
    this.brand = '',
    this.productName = '',
    this.displayName = '',
    this.category = 'unknown',
    this.personalTriggerMatches = const [],
    this.personalNote = '',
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
  final String brand;
  final String productName;
  final String displayName;
  final String category;

  /// PROMPT 55A — only present when the server stored/returned them.
  final List<PersonalTriggerMatch> personalTriggerMatches;

  /// PROMPT 55B — `personal_note` from the server (empty when absent).
  final String personalNote;

  ScanCheckState get checkState => scanCheckState(
        noVerdict: _isNoVerdictTier,
        safetyScore: safetyScore,
        skinOk: skinTypeCompatibility,
        flaggedCount: scanFlaggedCount(
          harmfulCount: harmfulIngredients.length,
          personalTriggerMatchCount: personalTriggerMatches.length,
        ),
      );

  /// Passed her check — see [passesScanCheck].
  bool get isSafe => passesScanCheck(checkState);

  /// Title for list/detail — never an ingredient (PROMPT 41B).
  String titleFor(AppLocalizations l10n) {
    final fromServer = displayName.trim().isNotEmpty
        ? displayName.trim()
        : productLabel.trim();
    if (fromServer.isNotEmpty &&
        !_looksLikeIngredientList(fromServer) &&
        !fromServer.toLowerCase().startsWith('unnamed ')) {
      // Prefer server display_name / product_label when already sanitized.
      if (displayName.trim().isNotEmpty) return displayName.trim();
    }
    return ScanProductTitle.displayName(
      l10n: l10n,
      brand: brand,
      productName: productName,
      customDisplayName: displayName,
      category: category,
      ingredientsText: ingredientsText,
    );
  }

  String resolvedCategory() => ScanProductTitle.resolveCategory(
        category: category,
        brand: brand,
        productName: productName,
        ingredientsText: ingredientsText,
      );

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
    final brand = (json['brand'] ?? '').toString().trim();
    final productName = (json['product_name'] ?? '').toString().trim();
    final displayName = (json['display_name'] ?? '').toString().trim();
    final category = ScanProductTitle.resolveCategory(
      category: (json['category'] ?? json['product_category'] ?? '').toString(),
      brand: brand,
      productName: productName,
      ingredientsText: (json['ingredients_text'] ?? '').toString(),
    );
    final label = _productLabelFromJson(
      json,
      brand: brand,
      productName: productName,
      displayName: displayName,
      category: category,
    );
    return ScanHistoryItem(
      scanId: json['scan_id'] as int,
      productLabel: label,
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
      brand: brand,
      productName: productName,
      displayName: displayName.isNotEmpty ? displayName : label,
      category: category,
      personalTriggerMatches: PersonalTriggerMatch.listFromJson(
        json['personal_trigger_matches'],
      ),
      personalNote: (json['personal_note'] ?? '').toString().trim(),
    );
  }

  static DateTime _parseScanDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toLocal();
    }
    return DateTime.now();
  }

  static bool _looksLikeIngredientList(String text) {
    final t = text.trim();
    if (t.contains(',')) return true;
    return false;
  }

  static String _productLabelFromJson(
    Map<String, dynamic> json, {
    required String brand,
    required String productName,
    required String displayName,
    required String category,
  }) {
    if (displayName.isNotEmpty && !_looksLikeIngredientList(displayName)) {
      return displayName;
    }
    final label = json['product_label'];
    if (label is String &&
        label.trim().isNotEmpty &&
        !_looksLikeIngredientList(label)) {
      return label.trim();
    }
    if (brand.isNotEmpty && productName.isNotEmpty) {
      return '$brand $productName';
    }
    if (productName.isNotEmpty) return productName;
    if (brand.isNotEmpty) return brand;
    // Never use first ingredient — leave empty; UI will localize Unnamed.
    return '';
  }

  ScanHistoryItem copyWith({
    String? productLabel,
    String? displayName,
    String? brand,
    String? productName,
    String? category,
  }) {
    return ScanHistoryItem(
      scanId: scanId,
      productLabel: productLabel ?? this.productLabel,
      ingredientsText: ingredientsText,
      skinType: skinType,
      compatibilityScore: compatibilityScore,
      safetyScore: safetyScore,
      skinTypeCompatibility: skinTypeCompatibility,
      harmfulIngredients: harmfulIngredients,
      medicalVerdict: medicalVerdict,
      recommendedAlternatives: recommendedAlternatives,
      scanDate: scanDate,
      naturalTip: naturalTip,
      guidance: guidance,
      ingredientConflicts: ingredientConflicts,
      brand: brand ?? this.brand,
      productName: productName ?? this.productName,
      displayName: displayName ?? this.displayName,
      category: category ?? this.category,
      personalTriggerMatches: personalTriggerMatches,
      personalNote: personalNote,
    );
  }

  /// History rows omit `analysis_source`; the server saves identity_only /
  /// partial / unverified scans with score 0, no flags and skin_ok=false.
  bool get _isNoVerdictTier =>
      safetyScore == 0 && harmfulIngredients.isEmpty && !skinTypeCompatibility;

  /// False for identity-only / partial / unverified scans (no score shown).
  bool get hasVerdict => !_isNoVerdictTier;

  bool get _isIdentityBlob =>
      ingredientsText.trimRight().endsWith('INGREDIENTS:');

  ScanAnalysisResult toAnalysisResult() {
    final noVerdict = _isNoVerdictTier;
    return ScanAnalysisResult(
      analysisSource: !noVerdict
          ? 'ingredients_from_photo'
          : (_isIdentityBlob ? 'identity_only' : 'name_lookup'),
      verification: noVerdict ? 'unverified' : 'verified',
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
      detectedBrand: brand,
      detectedProductName: productName,
      personalTriggerMatches: personalTriggerMatches,
      personalNote: personalNote,
    );
  }
}
