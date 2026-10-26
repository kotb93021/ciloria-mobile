/// Local irritation-detective domain models (no LLM).
library;

enum IrritationSignalKind { comfort, faceScan, manual }

/// How a checklist step was linked to a product for irritation logging.
enum ProductLinkage {
  /// Product name found in step text + INCI from scan archive.
  scanned,

  /// Product name found in step text (shelf), INCI may be missing.
  namedShelf,

  /// Weak index→shelf guess — never used in correlation.
  indexGuess,

  /// Step label only — never used in correlation.
  stepText;

  bool get eligibleForCorrelation =>
      this == ProductLinkage.scanned || this == ProductLinkage.namedShelf;
}

class ProductUsageEvent {
  const ProductUsageEvent({
    required this.id,
    required this.productKey,
    required this.productName,
    required this.usedAt,
    required this.slot,
    required this.stepIndex,
    this.stepLabel = '',
    this.ingredientsText = '',
    this.linkage = ProductLinkage.stepText,
  });

  final String id;
  final String productKey;
  final String productName;
  final DateTime usedAt;
  final String slot;
  final int stepIndex;
  final String stepLabel;
  final String ingredientsText;
  final ProductLinkage linkage;

  /// Only named shelf / scanned products enter the correlation engine.
  bool get eligibleForCorrelation =>
      linkage == ProductLinkage.scanned ||
      linkage == ProductLinkage.namedShelf;

  Map<String, dynamic> toJson() => {
        'id': id,
        'product_key': productKey,
        'product_name': productName,
        'used_at': usedAt.toIso8601String(),
        'slot': slot,
        'step_index': stepIndex,
        'step_label': stepLabel,
        'ingredients_text': ingredientsText,
        'linkage': linkage.name,
      };

  factory ProductUsageEvent.fromJson(Map<String, dynamic> json) {
    final linkageRaw = (json['linkage'] ?? '').toString();
    final linkage = ProductLinkage.values.firstWhere(
      (l) => l.name == linkageRaw,
      // Legacy rows without linkage: only keep if they already have INCI.
      orElse: () =>
          (json['ingredients_text']?.toString().trim().isNotEmpty ?? false)
              ? ProductLinkage.scanned
              : ProductLinkage.stepText,
    );
    return ProductUsageEvent(
      id: (json['id'] ?? '').toString(),
      productKey: (json['product_key'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      usedAt: DateTime.tryParse(json['used_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      slot: (json['slot'] ?? '').toString(),
      stepIndex: json['step_index'] is int
          ? json['step_index'] as int
          : int.tryParse('${json['step_index']}') ?? 0,
      stepLabel: (json['step_label'] ?? '').toString(),
      ingredientsText: (json['ingredients_text'] ?? '').toString(),
      linkage: linkage,
    );
  }
}

class ComfortReport {
  const ComfortReport({
    required this.id,
    required this.reportedAt,
    required this.slot,
    required this.irritated,
  });

  final String id;
  final DateTime reportedAt;
  final String slot;
  final bool irritated;

  Map<String, dynamic> toJson() => {
        'id': id,
        'reported_at': reportedAt.toIso8601String(),
        'slot': slot,
        'irritated': irritated,
      };

  factory ComfortReport.fromJson(Map<String, dynamic> json) {
    return ComfortReport(
      id: (json['id'] ?? '').toString(),
      reportedAt:
          DateTime.tryParse(json['reported_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      slot: (json['slot'] ?? '').toString(),
      irritated: json['irritated'] == true,
    );
  }
}

class IrritationSignal {
  const IrritationSignal({
    required this.id,
    required this.at,
    required this.kind,
    required this.weight,
    this.note = '',
  });

  final String id;
  final DateTime at;
  final IrritationSignalKind kind;
  /// Face-scan dips weigh more than comfort self-reports.
  final int weight;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'kind': kind.name,
        'weight': weight,
        'note': note,
      };

  factory IrritationSignal.fromJson(Map<String, dynamic> json) {
    final kindRaw = (json['kind'] ?? 'comfort').toString();
    final kind = IrritationSignalKind.values.firstWhere(
      (k) => k.name == kindRaw,
      orElse: () => IrritationSignalKind.comfort,
    );
    return IrritationSignal(
      id: (json['id'] ?? '').toString(),
      at: DateTime.tryParse(json['at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      kind: kind,
      weight: json['weight'] is int
          ? json['weight'] as int
          : int.tryParse('${json['weight']}') ?? 1,
      note: (json['note'] ?? '').toString(),
    );
  }
}

/// Quiet, relative finding shown only after hard thresholds.
class IrritationFinding {
  const IrritationFinding({
    required this.targetKey,
    required this.displayName,
    required this.irritationHits,
    required this.totalUses,
    required this.isIngredient,
    this.relatedProductNames = const [],
  });

  final String targetKey;
  final String displayName;
  final int irritationHits;
  final int totalUses;
  final bool isIngredient;
  final List<String> relatedProductNames;

  Map<String, dynamic> toJson() => {
        'target_key': targetKey,
        'display_name': displayName,
        'irritation_hits': irritationHits,
        'total_uses': totalUses,
        'is_ingredient': isIngredient,
        'related_product_names': relatedProductNames,
      };

  factory IrritationFinding.fromJson(Map<String, dynamic> json) {
    final related = json['related_product_names'];
    return IrritationFinding(
      targetKey: (json['target_key'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString(),
      irritationHits: json['irritation_hits'] is int
          ? json['irritation_hits'] as int
          : int.tryParse('${json['irritation_hits']}') ?? 0,
      totalUses: json['total_uses'] is int
          ? json['total_uses'] as int
          : int.tryParse('${json['total_uses']}') ?? 0,
      isIngredient: json['is_ingredient'] == true,
      relatedProductNames: related is List
          ? related.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Resolved product for a checklist step (may be null).
class ChecklistStepProduct {
  const ChecklistStepProduct({
    required this.productKey,
    required this.productName,
    this.ingredientsText = '',
    this.linkage = ProductLinkage.namedShelf,
  });

  final String productKey;
  final String productName;
  final String ingredientsText;
  final ProductLinkage linkage;
}
