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

  bool get isHigh => severity.toLowerCase() == 'high';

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
    );
  }
}
