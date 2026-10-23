class IngredientConflict {
  const IngredientConflict({
    required this.severity,
    required this.message,
    required this.productA,
    required this.productB,
    required this.conflictingWith,
    required this.familyA,
    required this.familyB,
    required this.reason,
    required this.sameProduct,
    this.guidance = '',
    this.footer = '',
    this.amItem = '',
    this.pmItem = '',
    this.reviewedByExpert = false,
  });

  final String severity;
  final String message;
  final String productA;
  final String productB;
  final String conflictingWith;
  final String familyA;
  final String familyB;
  final String reason;
  final bool sameProduct;
  final String guidance;
  final String footer;
  final String amItem;
  final String pmItem;
  final bool reviewedByExpert;

  /// Legacy: checker no longer emits `high`; treat as medium guidance.
  bool get isHigh => severity.toLowerCase() == 'high';

  bool get isInfo => severity.toLowerCase() == 'info';

  factory IngredientConflict.fromJson(Map<String, dynamic> json) {
    return IngredientConflict(
      severity: (json['severity'] ?? 'medium').toString(),
      message: (json['message'] ?? '').toString(),
      productA: (json['product_a'] ?? '').toString(),
      productB: (json['product_b'] ?? '').toString(),
      conflictingWith: (json['conflicting_with'] ?? json['product_b'] ?? '')
          .toString(),
      familyA: (json['family_a'] ?? '').toString(),
      familyB: (json['family_b'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      sameProduct: json['same_product'] == true,
      guidance: (json['guidance'] ?? '').toString(),
      footer: (json['footer'] ?? '').toString(),
      amItem: (json['am_item'] ?? '').toString(),
      pmItem: (json['pm_item'] ?? '').toString(),
      reviewedByExpert: json['reviewed_by_expert'] == true,
    );
  }
}
