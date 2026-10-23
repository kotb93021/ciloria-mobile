class ColorAnalysisResult {
  const ColorAnalysisResult({
    required this.undertone,
    required this.seasonBasic,
    required this.seasonDetailed,
    required this.confidence,
    this.coinsAwarded = 0,
    this.firstTime = false,
    this.accepted = true,
    this.vipDetailsLocked = false,
  });

  /// Client-side mirror of backend COLOR_ANALYSIS_MIN_CONFIDENCE.
  static const minConfidence = 65;

  final String undertone;
  final String seasonBasic;
  final String seasonDetailed;
  final int confidence;
  final int coinsAwarded;
  final bool firstTime;
  final bool accepted;
  final bool vipDetailsLocked;

  bool get isReliable =>
      accepted &&
      confidence >= minConfidence &&
      undertone.trim().isNotEmpty &&
      seasonBasic.trim().isNotEmpty;

  factory ColorAnalysisResult.fromJson(Map<String, dynamic> json) {
    final confidence = (json['confidence'] as num?)?.toInt() ?? 0;
    final accepted =
        json['accepted'] as bool? ?? (confidence >= minConfidence);
    return ColorAnalysisResult(
      undertone: (json['undertone'] ?? '').toString().trim().toLowerCase(),
      seasonBasic:
          (json['season_basic'] ?? '').toString().trim().toLowerCase(),
      seasonDetailed:
          (json['season_detailed'] ?? '').toString().trim().toLowerCase(),
      confidence: confidence,
      coinsAwarded: (json['coins_awarded'] as num?)?.toInt() ?? 0,
      firstTime: json['first_time'] as bool? ?? false,
      accepted: accepted,
      vipDetailsLocked: json['vip_details_locked'] as bool? ?? false,
    );
  }
}
