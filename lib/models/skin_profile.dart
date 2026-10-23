class SkinProfile {
  const SkinProfile({
    required this.userId,
    required this.skinType,
    required this.sensitivityLevel,
    this.cycleLength,
    this.periodLength,
    this.cycleStartDate,
  });

  final String userId;
  final String skinType;
  final String sensitivityLevel;
  final int? cycleLength;
  final int? periodLength;
  final String? cycleStartDate;

  factory SkinProfile.fromJson(Map<String, dynamic> json) {
    return SkinProfile(
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      skinType: (json['skin_type'] ?? json['skinType'] ?? '') as String,
      sensitivityLevel:
          (json['sensitivity_level'] ?? json['sensitivityLevel'] ?? '') as String,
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
      if (cycleLength != null) 'cycle_length': cycleLength,
      if (periodLength != null) 'period_length': periodLength,
      if (cycleStartDate != null) 'cycle_start_date': cycleStartDate,
    };
  }
}
