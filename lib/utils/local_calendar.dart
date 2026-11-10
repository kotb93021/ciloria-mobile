/// Local calendar helpers for daily tip day boundaries (PROMPT 41A).
class LocalCalendar {
  LocalCalendar._();

  /// Test seam — when set, [now] / [dateKey] use this instead of wall clock.
  static DateTime? debugNow;

  static DateTime now() => debugNow ?? DateTime.now();

  /// YYYY-MM-DD for the device-local calendar date of [moment].
  static String dateKey([DateTime? moment]) {
    final m = moment ?? now();
    final local = m.isUtc ? m.toLocal() : m;
    return _ymd(local.year, local.month, local.day);
  }

  /// YYYY-MM-DD for [utcMoment] shifted by [offsetMinutes] east of UTC.
  static String dateKeyFor(DateTime utcMoment, {required int offsetMinutes}) {
    final base = utcMoment.isUtc ? utcMoment : utcMoment.toUtc();
    final shifted = base.add(Duration(minutes: offsetMinutes));
    return _ymd(shifted.year, shifted.month, shifted.day);
  }

  static int tzOffsetMinutes([DateTime? moment]) {
    final m = moment ?? now();
    return m.timeZoneOffset.inMinutes;
  }

  static Duration durationUntilNextLocalMidnight([DateTime? moment]) {
    final m = moment ?? now();
    final local = m.isUtc ? m.toLocal() : m;
    final next = DateTime(local.year, local.month, local.day + 1);
    final wait = next.difference(local);
    if (wait.inMilliseconds <= 0) {
      return const Duration(seconds: 1);
    }
    return wait;
  }

  static String _ymd(int y, int m, int d) {
    final mm = m.toString().padLeft(2, '0');
    final dd = d.toString().padLeft(2, '0');
    return '$y-$mm-$dd';
  }
}

/// Cached tip payload including whether it belongs to a prior local day.
class DailyTipCacheEntry {
  const DailyTipCacheEntry({
    required this.tip,
    required this.localDate,
    required this.languageCode,
    required this.isOutdated,
  });

  final String tip;
  final String localDate;
  final String languageCode;
  final bool isOutdated;
}
