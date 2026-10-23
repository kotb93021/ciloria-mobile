class FaceScanResult {
  const FaceScanResult({
    required this.faceScanId,
    required this.acneScore,
    required this.pigmentationScore,
    required this.radianceScore,
    required this.overallScore,
    required this.summary,
    required this.advice,
    required this.concerns,
    required this.scanDate,
    this.estimatedSkinAge = 0,
  });

  final int faceScanId;
  final int acneScore;
  final int pigmentationScore;
  final int radianceScore;
  final int overallScore;
  final int estimatedSkinAge;
  final String summary;
  final String advice;
  final List<String> concerns;
  final DateTime scanDate;

  factory FaceScanResult.fromJson(Map<String, dynamic> json) {
    final concerns = json['concerns'];
    return FaceScanResult(
      faceScanId: json['face_scan_id'] as int? ?? 0,
      acneScore: json['acne_score'] as int? ?? 0,
      pigmentationScore: json['pigmentation_score'] as int? ?? 0,
      radianceScore: json['radiance_score'] as int? ?? 0,
      overallScore: json['overall_score'] as int? ?? 0,
      estimatedSkinAge: _asInt(json['estimated_skin_age']),
      summary: (json['summary'] ?? '').toString(),
      advice: (json['advice'] ?? '').toString(),
      concerns: concerns is List
          ? concerns.map((e) => e.toString()).toList()
          : const [],
      scanDate: DateTime.tryParse(json['scan_date']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
    );
  }

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
