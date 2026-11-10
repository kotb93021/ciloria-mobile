// Tolerant points API models — unknown/missing fields are ignored.

class PointsLevelProgress {
  const PointsLevelProgress({
    required this.level,
    required this.currentThreshold,
    this.nextThreshold,
    required this.pointsIntoLevel,
    required this.pointsToNext,
    required this.progressRatio,
  });

  final int level;
  final int currentThreshold;
  final int? nextThreshold;
  final int pointsIntoLevel;
  final int pointsToNext;
  final double progressRatio;

  bool get isMaxLevel => nextThreshold == null;

  factory PointsLevelProgress.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return PointsLevelProgress(
      level: _asInt(map['level']),
      currentThreshold: _asInt(map['current_threshold']),
      nextThreshold: map['next_threshold'] == null
          ? null
          : _asInt(map['next_threshold']),
      pointsIntoLevel: _asInt(map['points_into_level']),
      pointsToNext: _asInt(map['points_to_next']),
      progressRatio: _asDouble(map['progress_ratio']).clamp(0.0, 1.0),
    );
  }
}

class PointsStreak {
  const PointsStreak({
    required this.current,
    required this.best,
    required this.graceAvailable,
  });

  final int current;
  final int best;
  final bool graceAvailable;

  factory PointsStreak.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return PointsStreak(
      current: _asInt(map['current']),
      best: _asInt(map['best']),
      graceAvailable: map['grace_available'] == true,
    );
  }
}

class PointsMission {
  const PointsMission({
    required this.eventType,
    required this.done,
    required this.points,
  });

  final String eventType;
  final bool done;
  final int points;

  factory PointsMission.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return PointsMission(
      eventType: (map['event_type'] ?? '').toString(),
      done: map['done'] == true,
      points: _asInt(map['points']),
    );
  }
}

class PointsToday {
  const PointsToday({
    required this.dayKey,
    required this.earnedToday,
    required this.dailyCapRemaining,
    required this.missions,
  });

  final String dayKey;
  final int earnedToday;
  final int dailyCapRemaining;
  final List<PointsMission> missions;

  factory PointsToday.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    final raw = map['missions'];
    final missions = <PointsMission>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          missions.add(PointsMission.fromJson(item));
        } else if (item is Map) {
          missions.add(
            PointsMission.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return PointsToday(
      dayKey: (map['day_key'] ?? '').toString(),
      earnedToday: _asInt(map['earned_today']),
      dailyCapRemaining: _asInt(map['daily_cap_remaining']),
      missions: missions,
    );
  }
}

class PointsWeek {
  const PointsWeek({
    required this.weekKey,
    required this.routineDays,
    required this.goal,
  });

  final String weekKey;
  final int routineDays;
  final int goal;

  factory PointsWeek.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return PointsWeek(
      weekKey: (map['week_key'] ?? '').toString(),
      routineDays: _asInt(map['routine_days']),
      goal: _asInt(map['goal'], fallback: 5),
    );
  }
}

class PointsBalance {
  const PointsBalance({
    required this.spendableBalance,
    required this.lifetimePoints,
    required this.level,
    required this.levelProgress,
    required this.streak,
    required this.today,
    required this.week,
  });

  final int spendableBalance;
  final int lifetimePoints;
  final int level;
  final PointsLevelProgress levelProgress;
  final PointsStreak streak;
  final PointsToday today;
  final PointsWeek week;

  factory PointsBalance.fromJson(Map<String, dynamic> json) {
    return PointsBalance(
      spendableBalance: _asInt(json['spendable_balance']),
      lifetimePoints: _asInt(json['lifetime_points']),
      level: _asInt(json['level']),
      levelProgress: PointsLevelProgress.fromJson(
        json['level_progress'] is Map<String, dynamic>
            ? json['level_progress'] as Map<String, dynamic>
            : (json['level_progress'] is Map
                ? Map<String, dynamic>.from(json['level_progress'] as Map)
                : null),
      ),
      streak: PointsStreak.fromJson(
        json['streak'] is Map<String, dynamic>
            ? json['streak'] as Map<String, dynamic>
            : (json['streak'] is Map
                ? Map<String, dynamic>.from(json['streak'] as Map)
                : null),
      ),
      today: PointsToday.fromJson(
        json['today'] is Map<String, dynamic>
            ? json['today'] as Map<String, dynamic>
            : (json['today'] is Map
                ? Map<String, dynamic>.from(json['today'] as Map)
                : null),
      ),
      week: PointsWeek.fromJson(
        json['week'] is Map<String, dynamic>
            ? json['week'] as Map<String, dynamic>
            : (json['week'] is Map
                ? Map<String, dynamic>.from(json['week'] as Map)
                : null),
      ),
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'spendable_balance': spendableBalance,
        'lifetime_points': lifetimePoints,
        'level': level,
        'level_progress': {
          'level': levelProgress.level,
          'current_threshold': levelProgress.currentThreshold,
          'next_threshold': levelProgress.nextThreshold,
          'points_into_level': levelProgress.pointsIntoLevel,
          'points_to_next': levelProgress.pointsToNext,
          'progress_ratio': levelProgress.progressRatio,
        },
        'streak': {
          'current': streak.current,
          'best': streak.best,
          'grace_available': streak.graceAvailable,
        },
        'today': {
          'day_key': today.dayKey,
          'earned_today': today.earnedToday,
          'daily_cap_remaining': today.dailyCapRemaining,
          'missions': today.missions
              .map(
                (m) => {
                  'event_type': m.eventType,
                  'done': m.done,
                  'points': m.points,
                },
              )
              .toList(),
        },
        'week': {
          'week_key': week.weekKey,
          'routine_days': week.routineDays,
          'goal': week.goal,
        },
      };
}

class PointsEventResult {
  const PointsEventResult({
    required this.awarded,
    required this.points,
    this.reason,
    required this.spendableBalance,
    required this.lifetimePoints,
    required this.level,
    required this.streakCurrent,
  });

  final bool awarded;
  final int points;
  final String? reason;
  final int spendableBalance;
  final int lifetimePoints;
  final int level;
  final int streakCurrent;

  /// Definitive server answers — offline queue should drop the item.
  bool get isDefinitiveAnswer {
    if (awarded) return true;
    const definitive = {
      'already_awarded',
      'invalid_day',
      'cap_reached',
      'disabled',
      'inactive_rule',
      'zero_points',
    };
    return reason != null && definitive.contains(reason);
  }

  factory PointsEventResult.fromJson(Map<String, dynamic> json) {
    return PointsEventResult(
      awarded: json['awarded'] == true,
      points: _asInt(json['points']),
      reason: json['reason']?.toString(),
      spendableBalance: _asInt(json['spendable_balance']),
      lifetimePoints: _asInt(json['lifetime_points']),
      level: _asInt(json['level']),
      streakCurrent: _asInt(json['streak_current']),
    );
  }
}

/// Additive `points` object on POST /routine/daily-completion.
class RoutinePointsSummary {
  const RoutinePointsSummary({
    required this.awarded,
    required this.points,
    this.reason,
    required this.spendableBalance,
    required this.lifetimePoints,
    required this.level,
    required this.streakCurrent,
  });

  final bool awarded;
  final int points;
  final String? reason;
  final int spendableBalance;
  final int lifetimePoints;
  final int level;
  final int streakCurrent;

  factory RoutinePointsSummary.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return RoutinePointsSummary(
      awarded: map['awarded'] == true,
      points: _asInt(map['points']),
      reason: map['reason']?.toString(),
      spendableBalance: _asInt(map['spendable_balance']),
      lifetimePoints: _asInt(map['lifetime_points']),
      level: _asInt(map['level']),
      streakCurrent: _asInt(map['streak_current']),
    );
  }
}

class PointsLedgerEvent {
  const PointsLedgerEvent({
    required this.eventType,
    required this.points,
    required this.dayKey,
    this.createdAt,
    this.idempotencyKey,
  });

  final String eventType;
  final int points;
  final String dayKey;
  final String? createdAt;
  final String? idempotencyKey;

  factory PointsLedgerEvent.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return PointsLedgerEvent(
      eventType: (map['event_type'] ?? '').toString(),
      points: _asInt(map['points']),
      dayKey: (map['day_key'] ?? '').toString(),
      createdAt: map['created_at']?.toString(),
      idempotencyKey: map['idempotency_key']?.toString(),
    );
  }
}

class RewardItem {
  const RewardItem({
    required this.id,
    required this.title,
    required this.description,
    this.costPoints,
    required this.type,
    this.code = '',
    this.partnerName,
    this.imageUrl,
    this.stock,
    required this.active,
    required this.minLevel,
    required this.comingSoon,
  });

  final int id;
  final String title;
  final String description;
  final int? costPoints;
  final String type;
  /// Stable catalog code from the server (preferred over display text).
  final String code;
  final String? partnerName;
  final String? imageUrl;
  final int? stock;
  final bool active;
  final int minLevel;
  final bool comingSoon;

  factory RewardItem.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return RewardItem(
      id: _asInt(map['id']),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      costPoints: map['cost_points'] == null ? null : _asInt(map['cost_points']),
      type: (map['type'] ?? 'coupon').toString(),
      code: (map['code'] ?? map['reward_code'] ?? '').toString(),
      partnerName: map['partner_name']?.toString(),
      imageUrl: map['image_url']?.toString(),
      stock: map['stock'] == null ? null : _asInt(map['stock']),
      active: map['active'] != false,
      minLevel: _asInt(map['min_level']),
      comingSoon: map['coming_soon'] != false,
    );
  }
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _asDouble(Object? value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
