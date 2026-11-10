/// Local face-scan care course (كورس عناية) — not medical / not treatment.
enum CareCourseKind {
  care,
  improvement,
  maintenance,
}

enum CareCourseCtaMode {
  careOnly,
  chooseImproveOrMaintain,
}

class CareCourseFocusArea {
  const CareCourseFocusArea({
    required this.category,
    required this.why,
    required this.lookFor,
  });

  final String category;
  final String why;
  final String lookFor;

  Map<String, dynamic> toJson() => {
        'category': category,
        'why': why,
        'lookFor': lookFor,
      };

  factory CareCourseFocusArea.fromJson(Map<String, dynamic> json) {
    return CareCourseFocusArea(
      category: (json['category'] ?? '').toString(),
      why: (json['why'] ?? '').toString(),
      lookFor: (json['lookFor'] ?? json['look_for'] ?? '').toString(),
    );
  }
}

class CareCourseWeekOutline {
  const CareCourseWeekOutline({
    required this.weekNumber,
    required this.title,
    required this.bullets,
  });

  final int weekNumber;
  final String title;
  final List<String> bullets;

  Map<String, dynamic> toJson() => {
        'weekNumber': weekNumber,
        'title': title,
        'bullets': bullets,
      };

  factory CareCourseWeekOutline.fromJson(Map<String, dynamic> json) {
    final bullets = json['bullets'];
    return CareCourseWeekOutline(
      weekNumber: json['weekNumber'] as int? ??
          json['week_number'] as int? ??
          0,
      title: (json['title'] ?? '').toString(),
      bullets: bullets is List
          ? bullets.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Deterministic preview plan before the user starts.
class CareCoursePlan {
  const CareCoursePlan({
    required this.kind,
    required this.title,
    required this.durationWeeks,
    required this.focusAreas,
    required this.weeklyOutline,
    required this.disclaimer,
    required this.goalLabels,
    required this.faceScanId,
    required this.baselineOverall,
  });

  final CareCourseKind kind;
  final String title;
  final int durationWeeks;
  final List<CareCourseFocusArea> focusAreas;
  final List<CareCourseWeekOutline> weeklyOutline;
  final String disclaimer;
  final List<String> goalLabels;
  final int faceScanId;
  final int baselineOverall;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'title': title,
        'durationWeeks': durationWeeks,
        'focusAreas': focusAreas.map((e) => e.toJson()).toList(),
        'weeklyOutline': weeklyOutline.map((e) => e.toJson()).toList(),
        'disclaimer': disclaimer,
        'goalLabels': goalLabels,
        'faceScanId': faceScanId,
        'baselineOverall': baselineOverall,
      };

  factory CareCoursePlan.fromJson(Map<String, dynamic> json) {
    final focus = json['focusAreas'] ?? json['focus_areas'];
    final weeks = json['weeklyOutline'] ?? json['weekly_outline'];
    final goals = json['goalLabels'] ?? json['goal_labels'];
    return CareCoursePlan(
      kind: CareCourseKind.values.firstWhere(
        (k) => k.name == (json['kind'] ?? 'care').toString(),
        orElse: () => CareCourseKind.care,
      ),
      title: (json['title'] ?? '').toString(),
      durationWeeks: json['durationWeeks'] as int? ??
          json['duration_weeks'] as int? ??
          4,
      focusAreas: focus is List
          ? focus
              .whereType<Map>()
              .map((e) => CareCourseFocusArea.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      weeklyOutline: weeks is List
          ? weeks
              .whereType<Map>()
              .map((e) => CareCourseWeekOutline.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      disclaimer: (json['disclaimer'] ?? '').toString(),
      goalLabels: goals is List
          ? goals.map((e) => e.toString()).toList()
          : const [],
      faceScanId: json['faceScanId'] as int? ?? json['face_scan_id'] as int? ?? 0,
      baselineOverall: json['baselineOverall'] as int? ??
          json['baseline_overall'] as int? ??
          0,
    );
  }
}

/// Persisted active / stopped care course.
class CareCourse {
  const CareCourse({
    required this.userId,
    required this.kind,
    required this.title,
    required this.startedAt,
    required this.endsAt,
    required this.durationWeeks,
    required this.focusAreas,
    required this.weeklyOutline,
    required this.disclaimer,
    required this.goalLabels,
    required this.faceScanId,
    required this.baselineOverall,
    this.stopped = false,
  });

  final String userId;
  final CareCourseKind kind;
  final String title;
  final DateTime startedAt;
  final DateTime endsAt;
  final int durationWeeks;
  final List<CareCourseFocusArea> focusAreas;
  final List<CareCourseWeekOutline> weeklyOutline;
  final String disclaimer;
  final List<String> goalLabels;
  final int faceScanId;
  final int baselineOverall;
  final bool stopped;

  bool get isActive {
    if (stopped) return false;
    return !DateTime.now().isAfter(endsAt);
  }

  int get currentWeek {
    final elapsed = DateTime.now().difference(startedAt).inDays;
    final week = (elapsed ~/ 7) + 1;
    if (week < 1) return 1;
    if (week > durationWeeks) return durationWeeks;
    return week;
  }

  CareCourseWeekOutline? get thisWeekOutline {
    final week = currentWeek;
    for (final item in weeklyOutline) {
      if (item.weekNumber == week) return item;
    }
    return weeklyOutline.isEmpty ? null : weeklyOutline.last;
  }

  CareCourse copyWith({bool? stopped}) {
    return CareCourse(
      userId: userId,
      kind: kind,
      title: title,
      startedAt: startedAt,
      endsAt: endsAt,
      durationWeeks: durationWeeks,
      focusAreas: focusAreas,
      weeklyOutline: weeklyOutline,
      disclaimer: disclaimer,
      goalLabels: goalLabels,
      faceScanId: faceScanId,
      baselineOverall: baselineOverall,
      stopped: stopped ?? this.stopped,
    );
  }

  factory CareCourse.fromPlan({
    required String userId,
    required CareCoursePlan plan,
    DateTime? now,
  }) {
    final start = now ?? DateTime.now();
    return CareCourse(
      userId: userId,
      kind: plan.kind,
      title: plan.title,
      startedAt: start,
      endsAt: start.add(Duration(days: plan.durationWeeks * 7)),
      durationWeeks: plan.durationWeeks,
      focusAreas: plan.focusAreas,
      weeklyOutline: plan.weeklyOutline,
      disclaimer: plan.disclaimer,
      goalLabels: plan.goalLabels,
      faceScanId: plan.faceScanId,
      baselineOverall: plan.baselineOverall,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'kind': kind.name,
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'endsAt': endsAt.toIso8601String(),
        'durationWeeks': durationWeeks,
        'focusAreas': focusAreas.map((e) => e.toJson()).toList(),
        'weeklyOutline': weeklyOutline.map((e) => e.toJson()).toList(),
        'disclaimer': disclaimer,
        'goalLabels': goalLabels,
        'faceScanId': faceScanId,
        'baselineOverall': baselineOverall,
        'stopped': stopped,
      };

  factory CareCourse.fromJson(Map<String, dynamic> json) {
    final focus = json['focusAreas'] ?? json['focus_areas'];
    final weeks = json['weeklyOutline'] ?? json['weekly_outline'];
    final goals = json['goalLabels'] ?? json['goal_labels'];
    return CareCourse(
      userId: (json['userId'] ?? json['user_id'] ?? '').toString(),
      kind: CareCourseKind.values.firstWhere(
        (k) => k.name == (json['kind'] ?? 'care').toString(),
        orElse: () => CareCourseKind.care,
      ),
      title: (json['title'] ?? '').toString(),
      startedAt: DateTime.tryParse(
            (json['startedAt'] ?? json['started_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      endsAt: DateTime.tryParse(
            (json['endsAt'] ?? json['ends_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      durationWeeks: json['durationWeeks'] as int? ??
          json['duration_weeks'] as int? ??
          4,
      focusAreas: focus is List
          ? focus
              .whereType<Map>()
              .map((e) => CareCourseFocusArea.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      weeklyOutline: weeks is List
          ? weeks
              .whereType<Map>()
              .map((e) => CareCourseWeekOutline.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      disclaimer: (json['disclaimer'] ?? '').toString(),
      goalLabels: goals is List
          ? goals.map((e) => e.toString()).toList()
          : const [],
      faceScanId: json['faceScanId'] as int? ?? json['face_scan_id'] as int? ?? 0,
      baselineOverall: json['baselineOverall'] as int? ??
          json['baseline_overall'] as int? ??
          0,
      stopped: json['stopped'] == true,
    );
  }
}
