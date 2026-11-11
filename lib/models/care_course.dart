/// Server-driven face-scan care course — PROMPT 46 / 46D.
enum CareCourseKind {
  care,
  maintenance,
}

class CareCourseFocusArea {
  const CareCourseFocusArea({
    required this.category,
    required this.concerns,
    required this.concernLabels,
    required this.reason,
    required this.lookFor,
    this.durationDays = 0,
    this.categoryLabel = '',
    /// Soft compat — first concern code when server still sends singular.
    this.concern = '',
    this.concernLabel = '',
  });

  /// Machine category code (never show in UI — use [categoryLabel]).
  final String category;

  /// Machine concern codes ordered by importance (PROMPT 46D).
  final List<String> concerns;

  /// Server display strings for [concerns] — never invent in Dart.
  final List<String> concernLabels;

  final String reason;
  final List<String> lookFor;
  final int durationDays;

  /// Server display string — ar/en already localized.
  final String categoryLabel;

  /// Soft compat singular fields (first concern).
  final String concern;
  final String concernLabel;

  /// Legacy alias used by older UI.
  String get why => reason;

  /// Prefer server labels; never invent Arabic or show raw codes in UI.
  String get displayCategory => categoryLabel.trim();

  /// Joined concern labels from the server list (PROMPT 46D).
  /// Prefer rendering [displayConcernLabels] separately in UI.
  /// No Arabic literals in Dart — join with ASCII comma; chips avoid this path.
  String get displayConcern {
    final labels = displayConcernLabels;
    if (labels.isEmpty) return '';
    return labels.join(', ');
  }

  List<String> get displayConcernLabels {
    final labels = concernLabels
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (labels.isNotEmpty) return labels;
    final one = concernLabel.trim();
    return one.isEmpty ? const [] : [one];
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'category_label': categoryLabel,
        'concerns': concerns,
        'concern_labels': concernLabels,
        'concern': concern.isNotEmpty
            ? concern
            : (concerns.isNotEmpty ? concerns.first : ''),
        'concern_label': concernLabel.isNotEmpty
            ? concernLabel
            : (concernLabels.isNotEmpty ? concernLabels.first : ''),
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

    final concernsRaw = json['concerns'] ?? json['concernCodes'];
    List<String> concerns;
    if (concernsRaw is List) {
      concerns = concernsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    } else {
      final singular = (json['concern'] ?? '').toString();
      concerns = singular.isEmpty ? const [] : [singular];
    }

    final labelsRaw = json['concern_labels'] ?? json['concernLabels'];
    List<String> concernLabels;
    if (labelsRaw is List) {
      concernLabels =
          labelsRaw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList();
    } else {
      final singular =
          (json['concern_label'] ?? json['concernLabel'] ?? '').toString();
      concernLabels = singular.trim().isEmpty ? const [] : [singular.trim()];
    }

    final primaryConcern =
        concerns.isNotEmpty ? concerns.first : (json['concern'] ?? '').toString();
    final primaryLabel = concernLabels.isNotEmpty
        ? concernLabels.first
        : (json['concern_label'] ?? json['concernLabel'] ?? '').toString();

    return CareCourseFocusArea(
      category: (json['category'] ?? '').toString(),
      categoryLabel: (json['category_label'] ?? json['categoryLabel'] ?? '')
          .toString(),
      concerns: concerns,
      concernLabels: concernLabels,
      concern: primaryConcern,
      concernLabel: primaryLabel,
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
    required this.goalLabels,
    required this.faceScanId,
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
  final bool stopped;
  final String status;

  bool get isActive => !stopped && status == 'active';

  int get currentDay {
    final elapsed = DateTime.now().difference(startedAt).inDays + 1;
    if (durationDays <= 0) return elapsed.clamp(1, 9999);
    return elapsed.clamp(1, durationDays);
  }

  int get currentWeek {
    final week = ((currentDay - 1) ~/ 7) + 1;
    return week.clamp(1, durationWeeks <= 0 ? week : durationWeeks);
  }

  CareCourseWeekOutline? get thisWeekOutline {
    if (weeklyOutline.isEmpty) return null;
    final week = currentWeek;
    for (final w in weeklyOutline) {
      if (w.weekNumber == week) return w;
    }
    return weeklyOutline.last;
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
      stopped: stopped ?? this.stopped,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'type': kind.name,
        'title': title,
        'start_at': startedAt.toIso8601String(),
        'duration_weeks': durationWeeks,
        'duration_days': durationDays,
        'focus': focusAreas.map((e) => e.toJson()).toList(),
        'weekly_outline': weeklyOutline.map((e) => e.toJson()).toList(),
        'disclaimer': disclaimer,
        'goal_labels': goalLabels,
        'linked_face_scan_id': faceScanId,
        'status': status,
        'stopped': stopped,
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
    final focusAreas = focusRaw is List
        ? focusRaw
            .whereType<Map>()
            .map((e) => CareCourseFocusArea.fromJson(
                  Map<String, dynamic>.from(e),
                ))
            .toList()
        : const <CareCourseFocusArea>[];
    // Goals for routine prefill — display labels only (never raw codes).
    final goals = <String>[];
    for (final f in focusAreas) {
      goals.addAll(f.displayConcernLabels);
    }
    return CareCourse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: userId,
      kind: kind,
      title: (json['title'] ?? planMap?['title'] ?? '').toString(),
      startedAt: start,
      endsAt: start.add(Duration(days: days)),
      durationWeeks: weeks,
      durationDays: days,
      focusAreas: focusAreas,
      weeklyOutline: outlineRaw is List
          ? outlineRaw
              .whereType<Map>()
              .map((e) => CareCourseWeekOutline.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      disclaimer: (json['disclaimer'] ?? planMap?['disclaimer'] ?? '').toString(),
      goalLabels: goals,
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
          28,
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
          0,
      stopped: json['stopped'] == true,
      status: (json['status'] ?? 'active').toString(),
    );
  }

  static CareCourseKind kindForScore(num? score) {
    final s = score ?? 0;
    return s < 9 ? CareCourseKind.care : CareCourseKind.maintenance;
  }
}
