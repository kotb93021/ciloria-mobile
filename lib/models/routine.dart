import 'ingredient_conflict.dart';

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

  List<String> get morningStepsBrief => _briefSteps(morningSteps);
  List<String> get nightStepsBrief => _briefSteps(nightSteps);

  static List<String> _briefSteps(List<String> steps) {
    if (steps.length <= 3) {
      return steps;
    }
    return steps.take(3).toList();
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
              .whereType<Map<String, dynamic>>()
              .map(IngredientConflict.fromJson)
              .toList()
          : const [],
      cyclePhase: (json['cycle_phase'] ?? json['cyclePhase'] ?? 'normal')
          .toString()
          .toLowerCase(),
      cycleAdjusted: json['cycle_adjusted'] == true ||
          json['cycleAdjusted'] == true,
    );
  }

  static List<String> _readSteps(dynamic value) {
    if (value is List) {
      return value.map((step) => step.toString()).toList();
    }
    return const [];
  }
}
