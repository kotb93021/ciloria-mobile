/// Server-driven face-scan care course — PROMPT 46.
enum CareCourseKind {
  care,
  maintenance,
}

class CareCourseFocusArea {
  const CareCourseFocusArea({
    required this.category,
    required this.concern,
    required this.reason,
    required this.lookFor,
    this.durationDays = 0,
    this.categoryLabel = '',
    this.concernLabel = '',
  });

  /// Machine category code (never show in UI — use [categoryLabel]).
  final String category;

  /// Machine concern code (never show in UI — use [concernLabel]).
  final String concern;
  final String reason;
  final List<String> lookFor;
  final int durationDays;

  /// Server display string (PROMPT 46C) — ar/en already localized.
  final String categoryLabel;

  /// Server display string (PROMPT 46C) — ar/en already localized.
  final String concernLabel;

  /// Legacy alias used by older UI.
  String get why => reason;

  /// Prefer server labels; never invent Arabic or show raw codes in UI.
  String get displayCategory => categoryLabel.trim();

  String get displayConcern => concernLabel.trim();

  Map<String, dynamic> toJson() => {
        'category': category,
        'category_label': categoryLabel,
        'concern': concern,
        'concern_label': concernLabel,
        'reason': reason,
        'look_for': lookFor,
        'duration_days': durationDays,
      };

  factory CareCourseFocusArea.fromJson(Map<String, dynamic> json) {
    final look = json['look_for'] ?? json['lookFor'];
    List<String> bullets;
    if (look is List) {
      bullets = look.map((e) {
        if (e is Map) {
          final type = (e['ingredient_type'] ?? '').toString();
          final why = (e['why'] ?? '').toString();
          if (type.isNotEmpty && why.isNotEmpty) return '$type — $why';
          return type.isNotEmpty ? type : why;
        }
        return e.toString();
      }).where((e) => e.trim().isNotEmpty).toList();
    } else if (look != null) {
      bullets = [look.toString()];
    } else {
      bullets = const [];
    }
    return CareCourseFocusArea(
      category: (json['category'] ?? '').toString(),
      categoryLabel: (json['category_label'] ?? json['categoryLabel'] ?? '')
          .toString(),
      concern: (json['concern'] ?? '').toString(),
      concernLabel:
          (json['concern_label'] ?? json['concernLabel'] ?? '').toString(),
      reason: (json['reason'] ?? json['why'] ?? '').toString(),
      lookFor: bullets,
      durationDays: (json['duration_days'] as num?)?.toInt() ??
          (json['durationDays'] as num?)?.toInt() ??
          0,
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
        'week': weekNumber,
        'title': title,
        'bullets': bullets,
      };

  factory CareCourseWeekOutline.fromJson(Map<String, dynamic> json) {
    final bullets = json['bullets'];
    return CareCourseWeekOutline(
      weekNumber: (json['week'] as num?)?.toInt() ??
          (json['weekNumber'] as num?)?.toInt() ??
          (json['week_number'] as num?)?.toInt() ??
          0,
      title: (json['title'] ?? '').toString(),
      bullets: bullets is List
          ? bullets.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Active / stopped care course (server JSON + offline cache).
class CareCourse {
  const CareCourse({
    required this.id,
    required this.userId,
    required this.kind,
    required this.title,
    required this.startedAt,
    required this.endsAt,
    required this.durationWeeks,
    required this.durationDays,
    required this.focusAreas,
    required this.weeklyOutline,
    required this.disclaimer,
    required this.faceScanId,
    this.goalLabels = const [],
    this.baselineOverall = 0,
    this.stopped = false,
    this.status = 'active',
  });

  final int id;
  final String userId;
  final CareCourseKind kind;
  final String title;
  final DateTime startedAt;
  final DateTime endsAt;
  final int durationWeeks;
  final int durationDays;
  final List<CareCourseFocusArea> focusAreas;
  final List<CareCourseWeekOutline> weeklyOutline;
  final String disclaimer;
  final List<String> goalLabels;
  final int faceScanId;
  final int baselineOverall;
  final bool stopped;
  final String status;

  bool get isActive {
    if (stopped) return false;
    if (status != 'active') return false;
    return !DateTime.now().isAfter(endsAt);
  }

  int get currentWeek {
    final elapsed = DateTime.now().difference(startedAt).inDays;
    final week = (elapsed ~/ 7) + 1;
    if (week < 1) return 1;
    if (week > durationWeeks) return durationWeeks;
    return week;
  }

  int get currentDay {
    final elapsed = DateTime.now().difference(startedAt).inDays + 1;
    if (elapsed < 1) return 1;
    if (durationDays > 0 && elapsed > durationDays) return durationDays;
    return elapsed;
  }

  CareCourseWeekOutline? get thisWeekOutline {
    final week = currentWeek;
    for (final item in weeklyOutline) {
      if (item.weekNumber == week) return item;
    }
    return weeklyOutline.isEmpty ? null : weeklyOutline.last;
  }

  CareCourse copyWith({bool? stopped, String? status}) {
    return CareCourse(
      id: id,
      userId: userId,
      kind: kind,
      title: title,
      startedAt: startedAt,
      endsAt: endsAt,
      durationWeeks: durationWeeks,
      durationDays: durationDays,
      focusAreas: focusAreas,
      weeklyOutline: weeklyOutline,
      disclaimer: disclaimer,
      goalLabels: goalLabels,
      faceScanId: faceScanId,
      baselineOverall: baselineOverall,
      stopped: stopped ?? this.stopped,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'type': kind.name,
        'kind': kind.name,
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'start_at': startedAt.toIso8601String(),
        'endsAt': endsAt.toIso8601String(),
        'durationWeeks': durationWeeks,
        'duration_weeks': durationWeeks,
        'duration_days': durationDays,
        'focus': focusAreas.map((e) => e.toJson()).toList(),
        'focusAreas': focusAreas.map((e) => e.toJson()).toList(),
        'weekly_outline': weeklyOutline.map((e) => e.toJson()).toList(),
        'weeklyOutline': weeklyOutline.map((e) => e.toJson()).toList(),
        'disclaimer': disclaimer,
        'goalLabels': goalLabels,
        'linked_face_scan_id': faceScanId,
        'faceScanId': faceScanId,
        'baselineOverall': baselineOverall,
        'stopped': stopped,
        'status': status,
      };

  /// Parse server `/care-course/current` or `/start` body.
  factory CareCourse.fromServer(
    Map<String, dynamic> json, {
    required String userId,
  }) {
    final focusRaw = json['focus'] ?? json['focusAreas'] ?? json['focus_areas'];
    final weeksRaw =
        json['weekly_outline'] ?? json['weeklyOutline'] ?? json['weekly_outline'];
    final plan = json['plan'];
    final planMap = plan is Map ? Map<String, dynamic>.from(plan) : null;
    final outlineRaw = weeksRaw ?? planMap?['weekly_outline'];
    final type = (json['type'] ?? json['kind'] ?? 'care').toString();
    final kind = type == 'maintenance'
        ? CareCourseKind.maintenance
        : CareCourseKind.care;
    final start = DateTime.tryParse(
          (json['start_at'] ?? json['startedAt'] ?? '').toString(),
        ) ??
        DateTime.now();
    final weeks = (json['duration_weeks'] as num?)?.toInt() ??
        (json['durationWeeks'] as num?)?.toInt() ??
        (planMap?['duration_weeks'] as num?)?.toInt() ??
        4;
    final days = (json['duration_days'] as num?)?.toInt() ??
        (json['durationDays'] as num?)?.toInt() ??
        (planMap?['duration_days'] as num?)?.toInt() ??
        weeks * 7;
    final status = (json['status'] ?? 'active').toString();
    return CareCourse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: userId,
      kind: kind,
      title: (json['title'] ?? planMap?['title'] ?? '').toString(),
      startedAt: start,
      endsAt: start.add(Duration(days: days)),
      durationWeeks: weeks,
      durationDays: days,
      focusAreas: focusRaw is List
          ? focusRaw
              .whereType<Map>()
              .map((e) => CareCourseFocusArea.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      weeklyOutline: outlineRaw is List
          ? outlineRaw
              .whereType<Map>()
              .map((e) => CareCourseWeekOutline.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      disclaimer: (json['disclaimer'] ?? planMap?['disclaimer'] ?? '').toString(),
      goalLabels: const [],
      faceScanId: (json['linked_face_scan_id'] as num?)?.toInt() ??
          (json['faceScanId'] as num?)?.toInt() ??
          0,
      stopped: status != 'active',
      status: status,
    );
  }

  factory CareCourse.fromJson(Map<String, dynamic> json) {
    // Cached offline payloads may be either server shape or legacy local shape.
    if (json.containsKey('type') || json.containsKey('linked_face_scan_id')) {
      return CareCourse.fromServer(
        json,
        userId: (json['userId'] ?? json['user_id'] ?? '').toString(),
      );
    }
    final focus = json['focusAreas'] ?? json['focus_areas'] ?? json['focus'];
    final weeks = json['weeklyOutline'] ?? json['weekly_outline'];
    final goals = json['goalLabels'] ?? json['goal_labels'];
    final type = (json['kind'] ?? json['type'] ?? 'care').toString();
    return CareCourse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] ?? json['user_id'] ?? '').toString(),
      kind: type == 'maintenance'
          ? CareCourseKind.maintenance
          : CareCourseKind.care,
      title: (json['title'] ?? '').toString(),
      startedAt: DateTime.tryParse(
            (json['startedAt'] ?? json['started_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      endsAt: DateTime.tryParse(
            (json['endsAt'] ?? json['ends_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      durationWeeks: (json['durationWeeks'] as num?)?.toInt() ??
          (json['duration_weeks'] as num?)?.toInt() ??
          4,
      durationDays: (json['durationDays'] as num?)?.toInt() ??
          (json['duration_days'] as num?)?.toInt() ??
          0,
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
      faceScanId: (json['faceScanId'] as num?)?.toInt() ??
          (json['face_scan_id'] as num?)?.toInt() ??
          (json['linked_face_scan_id'] as num?)?.toInt() ??
          0,
      baselineOverall: (json['baselineOverall'] as num?)?.toInt() ??
          (json['baseline_overall'] as num?)?.toInt() ??
          0,
      stopped: json['stopped'] == true ||
          (json['status']?.toString() != null &&
              json['status'].toString() != 'active'),
      status: (json['status'] ?? (json['stopped'] == true ? 'stopped' : 'active'))
          .toString(),
    );
  }

  /// Score &lt; 9 → care CTA; otherwise maintenance (PROMPT 46).
  static CareCourseKind kindForScore(num? score) {
    final s = score ?? 0;
    return s < 9 ? CareCourseKind.care : CareCourseKind.maintenance;
  }
}
