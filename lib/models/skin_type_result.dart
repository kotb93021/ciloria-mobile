class SkinTypeResult {
  const SkinTypeResult({
    required this.skinType,
    required this.sensitivityLevel,
    this.confidence = 100,
    this.note = '',
    this.accepted = true,
    this.source = 'quiz',
  });

  final String skinType;
  final String sensitivityLevel;
  final int confidence;
  final String note;
  final bool accepted;
  final String source;

  bool get isReliable => accepted && skinType.isNotEmpty;

  factory SkinTypeResult.fromJson(Map<String, dynamic> json) {
    return SkinTypeResult(
      skinType: (json['skin_type'] ?? json['skinType'] ?? '').toString(),
      sensitivityLevel:
          (json['sensitivity_level'] ?? json['sensitivityLevel'] ?? '')
              .toString(),
      confidence: _asInt(json['confidence']),
      note: (json['note'] ?? '').toString(),
      accepted: json['accepted'] != false,
      source: (json['source'] ?? 'visual').toString(),
    );
  }

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
