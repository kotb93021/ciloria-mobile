/// Menstrual-cycle timeline UI — phase identity follows the API.
///
/// Canonical phase windows match the server (`compute_cycle_phase` /
/// `MenstrualCycle.current_phase`): 0-based day-in-cycle =
/// `(today - start).days % cycleLength`
///   menstrual  [0, periodLength)
///   follicular [periodLength, 13)
///   ovulation  [13, 16)
///   luteal     [16, cycleLength)
///
/// Prefer `profile['current_phase']` from GET /profile. Local math is only a
/// fallback when the API field is missing, and uses the same windows.
class CycleTimelineSnapshot {
  const CycleTimelineSnapshot({
    required this.dayInCycle,
    required this.cycleLength,
    required this.periodLength,
    required this.phase,
    required this.daysIntoPhase,
    required this.daysLeftInPhase,
    required this.daysUntilPeriod,
    required this.progress,
  });

  final int dayInCycle;
  final int cycleLength;
  final int periodLength;
  final CyclePhase phase;
  final int daysIntoPhase;
  final int daysLeftInPhase;
  final int daysUntilPeriod;

  /// 0..1 position through the full cycle.
  final double progress;
}

enum CyclePhase {
  menstrual,
  follicular,
  ovulation,
  luteal,
}

class CycleTimeline {
  CycleTimeline._();

  /// Server ovulation window (0-based day index): [13, 16).
  static const ovulationStartIndex = 13;
  static const ovulationEndExclusive = 16;

  static CycleTimelineSnapshot? fromProfile(Map<String, dynamic>? profile) {
    if (profile == null) {
      return null;
    }

    final cycleLength = _asInt(profile['cycle_length']) ?? 28;
    final periodLength = (_asInt(profile['period_length']) ?? 5).clamp(2, 10);
    final startRaw = profile['cycle_start_date']?.toString();
    if (startRaw == null || startRaw.trim().isEmpty) {
      return null;
    }

    final start = DateTime.tryParse(startRaw.trim());
    if (start == null) {
      return null;
    }

    final safeCycle = cycleLength.clamp(20, 45);
    final today = DateTime.now();
    final startDate = DateTime(start.year, start.month, start.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    final elapsed = todayDate.difference(startDate).inDays;
    if (elapsed < 0) {
      return null;
    }

    // 0-based index — identical to server `(today - start).days % length`.
    final dayIndex = elapsed % safeCycle;
    final dayInCycle = dayIndex + 1;

    final derived = phaseFromDayIndex(dayIndex, periodLength);
    final apiPhase = parsePhaseKey(profile['current_phase']?.toString());
    final phase = apiPhase ?? derived;

    final bounds = phaseBounds(
      phase: phase,
      periodLength: periodLength,
      cycleLength: safeCycle,
    );
    final phaseStart = bounds.$1;
    final phaseEnd = bounds.$2;

    final daysIntoPhase = dayInCycle - phaseStart;
    final daysLeftInPhase = (phaseEnd - dayInCycle).clamp(0, safeCycle);
    final daysUntilPeriod =
        dayInCycle >= safeCycle ? 0 : (safeCycle - dayInCycle);

    return CycleTimelineSnapshot(
      dayInCycle: dayInCycle,
      cycleLength: safeCycle,
      periodLength: periodLength,
      phase: phase,
      daysIntoPhase: daysIntoPhase,
      daysLeftInPhase: daysLeftInPhase,
      daysUntilPeriod: daysUntilPeriod,
      progress: dayIndex / safeCycle,
    );
  }

  /// Same windows as `nadara_core.models.compute_cycle_phase`.
  static CyclePhase phaseFromDayIndex(int dayIndex, int periodLength) {
    final period = periodLength.clamp(1, 12);
    if (dayIndex < period) {
      return CyclePhase.menstrual;
    }
    if (dayIndex < ovulationStartIndex) {
      return CyclePhase.follicular;
    }
    if (dayIndex < ovulationEndExclusive) {
      return CyclePhase.ovulation;
    }
    return CyclePhase.luteal;
  }

  static CyclePhase? parsePhaseKey(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'menstrual':
        return CyclePhase.menstrual;
      case 'follicular':
        return CyclePhase.follicular;
      case 'ovulation':
        return CyclePhase.ovulation;
      case 'luteal':
        return CyclePhase.luteal;
      default:
        return null;
    }
  }

  static String phaseKey(CyclePhase phase) => switch (phase) {
        CyclePhase.menstrual => 'menstrual',
        CyclePhase.follicular => 'follicular',
        CyclePhase.ovulation => 'ovulation',
        CyclePhase.luteal => 'luteal',
      };

  /// Inclusive 1-based day bounds for UI progress within a phase.
  static (int, int) phaseBounds({
    required CyclePhase phase,
    required int periodLength,
    required int cycleLength,
  }) {
    final period = periodLength.clamp(1, 12);
    final cycle = cycleLength.clamp(20, 45);
    return switch (phase) {
      CyclePhase.menstrual => (1, period),
      CyclePhase.follicular => (period + 1, ovulationStartIndex),
      CyclePhase.ovulation => (
          ovulationStartIndex + 1,
          ovulationEndExclusive,
        ),
      CyclePhase.luteal => (ovulationEndExclusive + 1, cycle),
    };
  }

  static int? _asInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}
