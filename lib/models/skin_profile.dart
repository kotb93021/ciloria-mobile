import 'sensitivity_choice.dart';

class SkinProfile {
  const SkinProfile({
    required this.userId,
    required this.skinType,
    required this.sensitivityLevel,
    this.sensitivityMode,
    this.sensitivityTriggers = const [],
    this.cycleLength,
    this.periodLength,
    this.cycleStartDate,
  });

  final String userId;
  final String skinType;
  final String sensitivityLevel;

  /// PROMPT 55A — none | all | specific (null on old servers).
  final String? sensitivityMode;

  /// PROMPT 55A — subset of [kSensitivityTriggerCodes]; [] unless specific.
  final List<String> sensitivityTriggers;
  final int? cycleLength;
  final int? periodLength;
  final String? cycleStartDate;

  factory SkinProfile.fromJson(Map<String, dynamic> json) {
    final mode = sensitivityModeFromProfile({
      'sensitivity_mode': json['sensitivity_mode'] ?? json['sensitivityMode'],
      'sensitivity_level':
          json['sensitivity_level'] ?? json['sensitivityLevel'],
    });
    final rawTriggers =
        json['sensitivity_triggers'] ?? json['sensitivityTriggers'];
    return SkinProfile(
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      skinType: (json['skin_type'] ?? json['skinType'] ?? '') as String,
      sensitivityLevel:
          (json['sensitivity_level'] ?? json['sensitivityLevel'] ?? '') as String,
      sensitivityMode: mode,
      sensitivityTriggers:
          mode == kSensitivityModeSpecific && rawTriggers is List
              ? normalizeSensitivityTriggers(rawTriggers)
              : const [],
      cycleLength: json['cycle_length'] as int? ?? json['cycleLength'] as int?,
      periodLength: json['period_length'] as int? ?? json['periodLength'] as int?,
      cycleStartDate: json['cycle_start_date'] as String? ??
          json['cycleStartDate'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'skin_type': skinType,
      'sensitivity_level': sensitivityLevel,
      if (sensitivityMode != null) 'sensitivity_mode': sensitivityMode,
      if (sensitivityMode != null)
        'sensitivity_triggers': sensitivityMode == kSensitivityModeSpecific
            ? sensitivityTriggers
            : const <String>[],
      if (cycleLength != null) 'cycle_length': cycleLength,
      if (periodLength != null) 'period_length': periodLength,
      if (cycleStartDate != null) 'cycle_start_date': cycleStartDate,
    };
  }
}
