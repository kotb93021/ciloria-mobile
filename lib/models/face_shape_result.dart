class FaceShapeResult {
  const FaceShapeResult({
    required this.shape,
    required this.confidence,
    this.note = '',
    this.coinsAwarded = 0,
    this.firstTime = false,
    this.accepted = true,
  });

  /// Client-side mirror of backend FACE_SHAPE_MIN_CONFIDENCE.
  static const minConfidence = 65;

  final String shape;
  final int confidence;
  final String note;
  final int coinsAwarded;
  final bool firstTime;
  final bool accepted;

  bool get isReliable =>
      accepted && confidence >= minConfidence && shape.trim().isNotEmpty;

  factory FaceShapeResult.fromJson(Map<String, dynamic> json) {
    final confidence = (json['confidence'] as num?)?.toInt() ?? 0;
    final accepted = json['accepted'] as bool? ?? (confidence >= minConfidence);
    return FaceShapeResult(
      shape: (json['shape'] ?? '').toString().trim().toLowerCase(),
      confidence: confidence,
      note: (json['note'] ?? '').toString().trim(),
      coinsAwarded: (json['coins_awarded'] as num?)?.toInt() ?? 0,
      firstTime: json['first_time'] as bool? ?? false,
      accepted: accepted,
    );
  }
}
