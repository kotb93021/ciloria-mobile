class TreatmentCourseProduct {
  const TreatmentCourseProduct({
    required this.productName,
    required this.brand,
    required this.reason,
  });

  final String productName;
  final String brand;
  final String reason;

  Map<String, dynamic> toJson() => {
        'product_name': productName,
        'brand': brand,
        'reason': reason,
      };

  factory TreatmentCourseProduct.fromJson(Map<String, dynamic> json) {
    return TreatmentCourseProduct(
      productName: (json['product_name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
    );
  }
}

class TreatmentCheckIn {
  const TreatmentCheckIn({
    required this.at,
    required this.imagePath,
    required this.overallScore,
    this.faceScanId = 0,
  });

  final DateTime at;
  final String imagePath;
  final int overallScore;
  final int faceScanId;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'image_path': imagePath,
        'overall_score': overallScore,
        'face_scan_id': faceScanId,
      };

  factory TreatmentCheckIn.fromJson(Map<String, dynamic> json) {
    return TreatmentCheckIn(
      at: DateTime.tryParse(json['at']?.toString() ?? '') ?? DateTime.now(),
      imagePath: (json['image_path'] ?? '').toString(),
      overallScore: json['overall_score'] as int? ?? 0,
      faceScanId: json['face_scan_id'] as int? ?? 0,
    );
  }
}

class TreatmentCourse {
  const TreatmentCourse({
    required this.userId,
    required this.startAt,
    required this.endAt,
    required this.courseTitle,
    required this.focus,
    required this.products,
    required this.checkIns,
    this.baselineOverall = 0,
    this.summary = '',
    this.concerns = const [],
    this.endCardDismissed = false,
  });

  static const durationDays = 15;
  static const minCheckInsForCompare = 5;

  final String userId;
  final DateTime startAt;
  final DateTime endAt;
  final String courseTitle;
  final String focus;
  final List<TreatmentCourseProduct> products;
  final List<TreatmentCheckIn> checkIns;
  final int baselineOverall;
  final String summary;
  final List<String> concerns;
  final bool endCardDismissed;

  bool get isActive {
    final now = DateTime.now();
    return !now.isBefore(startAt) && now.isBefore(endAt);
  }

  bool get hasEnded => !isActive;

  int get dayNumber {
    final elapsed = DateTime.now().difference(startAt).inDays + 1;
    return elapsed.clamp(1, durationDays);
  }

  int get daysRemaining {
    final left = endAt.difference(DateTime.now()).inDays;
    return left.clamp(0, durationDays);
  }

  double get progress =>
      ((DateTime.now().difference(startAt).inMinutes) /
              endAt.difference(startAt).inMinutes)
          .clamp(0.0, 1.0);

  bool get canShowBeforeAfter =>
      hasEnded && checkIns.length >= minCheckInsForCompare;

  TreatmentCheckIn? get beforePhoto =>
      checkIns.isEmpty ? null : checkIns.first;

  TreatmentCheckIn? get afterPhoto =>
      checkIns.length < 2 ? null : checkIns.last;

  TreatmentCourse copyWith({
    List<TreatmentCheckIn>? checkIns,
    bool? endCardDismissed,
  }) {
    return TreatmentCourse(
      userId: userId,
      startAt: startAt,
      endAt: endAt,
      courseTitle: courseTitle,
      focus: focus,
      products: products,
      checkIns: checkIns ?? this.checkIns,
      baselineOverall: baselineOverall,
      summary: summary,
      concerns: concerns,
      endCardDismissed: endCardDismissed ?? this.endCardDismissed,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'course_title': courseTitle,
        'focus': focus,
        'products': products.map((p) => p.toJson()).toList(),
        'check_ins': checkIns.map((c) => c.toJson()).toList(),
        'baseline_overall': baselineOverall,
        'summary': summary,
        'concerns': concerns,
        'end_card_dismissed': endCardDismissed,
      };

  factory TreatmentCourse.fromJson(Map<String, dynamic> json) {
    final products = json['products'];
    final checkIns = json['check_ins'];
    final concerns = json['concerns'];
    return TreatmentCourse(
      userId: (json['user_id'] ?? '').toString(),
      startAt: DateTime.tryParse(json['start_at']?.toString() ?? '') ??
          DateTime.now(),
      endAt: DateTime.tryParse(json['end_at']?.toString() ?? '') ??
          DateTime.now().add(const Duration(days: durationDays)),
      courseTitle: (json['course_title'] ?? '').toString(),
      focus: (json['focus'] ?? '').toString(),
      products: products is List
          ? products
              .whereType<Map<String, dynamic>>()
              .map(TreatmentCourseProduct.fromJson)
              .toList()
          : const [],
      checkIns: checkIns is List
          ? checkIns
              .whereType<Map<String, dynamic>>()
              .map(TreatmentCheckIn.fromJson)
              .toList()
          : const [],
      baselineOverall: json['baseline_overall'] as int? ?? 0,
      summary: (json['summary'] ?? '').toString(),
      concerns: concerns is List
          ? concerns.map((e) => e.toString()).toList()
          : const [],
      endCardDismissed: json['end_card_dismissed'] as bool? ?? false,
    );
  }
}
