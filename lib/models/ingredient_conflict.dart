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
    this.ruleId = '',
    this.slotA = 'unknown',
    this.slotB = 'unknown',
    this.alreadySeparated = false,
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
  final String ruleId;
  final String slotA;
  final String slotB;
  final bool alreadySeparated;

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
      ruleId: (json['rule_id'] ?? '').toString(),
      slotA: (json['slot_a'] ?? 'unknown').toString(),
      slotB: (json['slot_b'] ?? 'unknown').toString(),
      alreadySeparated: json['already_separated'] == true,
    );
  }
}

/// Free/Standard tip card from `ingredient_conflicts_basic` / `conflicts_basic`.
class IngredientConflictBasic {
  const IngredientConflictBasic({
    required this.ruleId,
    required this.severity,
    required this.productA,
    required this.productB,
    required this.basicMessage,
    this.slotA = 'unknown',
    this.slotB = 'unknown',
    this.footer = '',
  });

  final String ruleId;
  final String severity;
  final String productA;
  final String productB;
  final String slotA;
  final String slotB;
  final String basicMessage;
  final String footer;

  factory IngredientConflictBasic.fromJson(Map<String, dynamic> json) {
    return IngredientConflictBasic(
      ruleId: (json['rule_id'] ?? '').toString(),
      severity: (json['severity'] ?? 'medium').toString(),
      productA: (json['product_a'] ?? '').toString(),
      productB: (json['product_b'] ?? '').toString(),
      slotA: (json['slot_a'] ?? 'unknown').toString(),
      slotB: (json['slot_b'] ?? 'unknown').toString(),
      basicMessage: (json['basic_message'] ?? '').toString(),
      footer: (json['footer'] ?? '').toString(),
    );
  }
}

class ConflictCheckResult {
  const ConflictCheckResult({
    this.conflicts = const [],
    this.conflictsBasic = const [],
    this.isVip = false,
    this.checkedCount = 0,
    this.skippedCount = 0,
    this.skippedNames = const [],
  });

  final List<IngredientConflict> conflicts;
  final List<IngredientConflictBasic> conflictsBasic;
  final bool isVip;

  /// Products that had real INCI and were checked.
  final int checkedCount;

  /// Routine/request products without resolvable INCI.
  final int skippedCount;
  final List<String> skippedNames;

  int get totalConsidered => checkedCount + skippedCount;

  int get actionableTipCount {
    if (conflicts.isNotEmpty) {
      return conflicts.where((c) => !c.alreadySeparated).length;
    }
    return conflictsBasic.length;
  }
}
