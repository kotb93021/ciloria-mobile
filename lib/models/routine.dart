import 'ingredient_conflict.dart';
import 'scan_analysis_result.dart';

class RoutineCategoryProduct {
  const RoutineCategoryProduct({
    required this.id,
    required this.name,
    this.when = const [],
  });

  final int id;
  final String name;
  final List<String> when;

  factory RoutineCategoryProduct.fromJson(Map<String, dynamic> json) {
    final whenRaw = json['when'];
    return RoutineCategoryProduct(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      when: whenRaw is List
          ? whenRaw.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class RoutineCategoryGroup {
  const RoutineCategoryGroup({
    required this.key,
    this.products = const [],
  });

  final String key;
  final List<RoutineCategoryProduct> products;

  factory RoutineCategoryGroup.fromJson(Map<String, dynamic> json) {
    final products = json['products'];
    return RoutineCategoryGroup(
      key: (json['key'] ?? '').toString(),
      products: products is List
          ? products
              .whereType<Map>()
              .map(
                (e) => RoutineCategoryProduct.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}

class RoutineMissingCategory {
  const RoutineMissingCategory({
    required this.key,
    this.required = true,
    this.reasonShort = '',
    this.guidance,
    this.uncertain = false,
    this.reasonCode = '',
    this.leftOutIds = const [],
  });

  final String key;
  final bool required;
  final String reasonShort;
  final ScanGuidance? guidance;
  final bool uncertain;

  /// PROMPT 30B/31A additive — empty when legacy backend omits the field.
  /// Values: none_owned | left_out_by_scan | maybe_unknown
  final String reasonCode;

  /// Scan ids of excluded products whose category equals this missing key.
  final List<int> leftOutIds;

  factory RoutineMissingCategory.fromJson(Map<String, dynamic> json) {
    final rawGuidance = json['guidance'];
    ScanGuidance? guidance;
    if (rawGuidance is Map) {
      guidance = ScanGuidance.fromJson(Map<String, dynamic>.from(rawGuidance));
      if (!guidance.hasContent) {
        guidance = null;
      }
    }
    final leftRaw = json['left_out_ids'] ?? json['leftOutIds'];
    return RoutineMissingCategory(
      key: (json['key'] ?? '').toString(),
      required: json['required'] != false,
      reasonShort: (json['reason_short'] ?? json['reasonShort'] ?? '')
          .toString(),
      guidance: guidance,
      uncertain: json['uncertain'] == true,
      reasonCode: (json['reason_code'] ?? json['reasonCode'] ?? '')
          .toString()
          .trim(),
      leftOutIds: leftRaw is List
          ? leftRaw
              .map((e) => (e as num?)?.toInt() ?? int.tryParse('$e') ?? 0)
              .where((e) => e > 0)
              .toList()
          : const [],
    );
  }
}

class Routine {
  const Routine({
    required this.skinType,
    required this.skinConcern,
    required this.morningSteps,
    required this.nightSteps,
    required this.expertAdvice,
    this.missingEssentialSteps = const [],
    this.ingredientConflicts = const [],
    this.cyclePhase = 'normal',
    this.cycleAdjusted = false,
    this.categories = const [],
    this.excludedCount = 0,
    this.excludedIds = const [],
    this.unscannedCount = 0,
    this.unscannedNames = const [],
    this.missing = const [],
    this.chatPrefillKey = '',
  });

  final String skinType;
  final String skinConcern;
  final List<String> morningSteps;
  final List<String> nightSteps;
  final String expertAdvice;
  final List<String> missingEssentialSteps;
  final List<IngredientConflict> ingredientConflicts;
  final String cyclePhase;
  final bool cycleAdjusted;

  /// PROMPT 27A/B additive — empty when legacy backend omits fields.
  final List<RoutineCategoryGroup> categories;
  final int excludedCount;
  final List<int> excludedIds;
  final int unscannedCount;

  /// PROMPT 30B/31B additive — empty when legacy backend omits the field.
  final List<String> unscannedNames;
  final List<RoutineMissingCategory> missing;
  final String chatPrefillKey;

  bool get hasCategoryLayout => categories.isNotEmpty || missing.isNotEmpty;

  bool get isEmptyEligible =>
      categories.isEmpty &&
      morningSteps.isEmpty &&
      nightSteps.isEmpty &&
      (excludedCount > 0 || unscannedCount > 0 || missing.isNotEmpty);

  List<String> get morningStepsBrief => _briefSteps(morningSteps);
  List<String> get nightStepsBrief => _briefSteps(nightSteps);

  static List<String> _briefSteps(List<String> steps) {
    if (steps.length <= 3) {
      return steps;
    }
    return steps.take(3).toList();
  }

  /// Fixed display order for category sections (empty groups omitted by UI).
  static const List<String> categoryDisplayOrder = [
    'cleansers_removers',
    'toners_mists',
    'serums_treatments',
    'exfoliators',
    'moisturizers_barrier',
    'sun_care',
    'eye_care',
    'masks_extras',
    // Legacy short keys (old cached routines).
    'cleanser',
    'toner',
    'treatment',
    'moisturizer',
    'sunscreen',
    'exfoliant',
    'mask',
    'unknown',
  ];

  List<RoutineCategoryGroup> get categoriesInDisplayOrder {
    final byKey = {for (final c in categories) c.key: c};
    final out = <RoutineCategoryGroup>[];
    for (final key in categoryDisplayOrder) {
      final group = byKey[key];
      if (group != null && group.products.isNotEmpty) {
        out.add(group);
      }
    }
    for (final c in categories) {
      if (!categoryDisplayOrder.contains(c.key) && c.products.isNotEmpty) {
        out.add(c);
      }
    }
    return out;
  }

  Map<String, dynamic> toJson() {
    return {
      'skin_type': skinType,
      'skin_concern': skinConcern,
      'morning_steps': morningSteps,
      'night_steps': nightSteps,
      'expert_advice': expertAdvice,
      'missing_essential_steps': missingEssentialSteps,
      'cycle_phase': cyclePhase,
      'cycle_adjusted': cycleAdjusted,
    };
  }

  factory Routine.fromJson(Map<String, dynamic> json) {
    final conflicts = json['ingredient_conflicts'];
    final categoriesRaw = json['categories'];
    final missingRaw = json['missing'];
    final excludedIdsRaw = json['excluded_ids'] ?? json['excludedIds'];
    return Routine(
      skinType: (json['skin_type'] ?? json['skinType'] ?? '') as String,
      skinConcern: (json['skin_concern'] ?? json['skinConcern'] ?? '') as String,
      morningSteps: _readSteps(json['morning_steps'] ?? json['morningSteps']),
      nightSteps: _readSteps(json['night_steps'] ?? json['nightSteps']),
      expertAdvice:
          (json['expert_advice'] ?? json['expertAdvice'] ?? '') as String,
      missingEssentialSteps: _readSteps(
        json['missing_essential_steps'] ?? json['missingEssentialSteps'],
      ),
      ingredientConflicts: conflicts is List
          ? conflicts
              .whereType<Map>()
              .map(
                (e) => IngredientConflict.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      cyclePhase: (json['cycle_phase'] ?? json['cyclePhase'] ?? 'normal')
          .toString()
          .toLowerCase(),
      cycleAdjusted: json['cycle_adjusted'] == true ||
          json['cycleAdjusted'] == true,
      categories: categoriesRaw is List
          ? categoriesRaw
              .whereType<Map>()
              .map(
                (e) => RoutineCategoryGroup.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      excludedCount: (json['excluded_count'] as num?)?.toInt() ??
          (json['excludedCount'] as num?)?.toInt() ??
          0,
      excludedIds: excludedIdsRaw is List
          ? excludedIdsRaw
              .map((e) => (e as num?)?.toInt() ?? int.tryParse('$e') ?? 0)
              .where((e) => e > 0)
              .toList()
          : const [],
      unscannedCount: (json['unscanned_count'] as num?)?.toInt() ??
          (json['unscannedCount'] as num?)?.toInt() ??
          0,
      unscannedNames: () {
        final raw = json['unscanned_names'] ?? json['unscannedNames'];
        if (raw is! List) return const <String>[];
        return raw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }(),
      missing: missingRaw is List
          ? missingRaw
              .whereType<Map>()
              .map(
                (e) => RoutineMissingCategory.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      chatPrefillKey:
          (json['chat_prefill_key'] ?? json['chatPrefillKey'] ?? '')
              .toString(),
    );
  }

  static List<String> _readSteps(dynamic value) {
    if (value is List) {
      return value.map((step) => step.toString()).toList();
    }
    return const [];
  }
}
