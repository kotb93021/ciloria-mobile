import 'package:flutter/material.dart';

/// Which routine window is active (exactly one at any moment).
enum RoutineWindowSlot { morning, evening }

/// Derived morning/evening windows from reminder times (device local clock).
///
/// Morning = [morningStart, eveningStart). Evening = [eveningStart, next morningStart).
/// [windowKey] = local calendar date of the window **start** + `am`|`pm`.
/// Evening after midnight still belongs to the previous calendar date's `pm`.
@immutable
class RoutineWindow {
  const RoutineWindow({
    required this.slot,
    required this.start,
    required this.end,
    required this.windowKey,
  });

  final RoutineWindowSlot slot;
  final DateTime start;
  final DateTime end;

  /// e.g. `2026-10-26am` / `2026-10-26pm`
  final String windowKey;

  String get dateKey => windowKey.substring(0, 10);

  String get apiSlot =>
      slot == RoutineWindowSlot.morning ? 'morning' : 'evening';

  bool contains(DateTime now) =>
      !now.isBefore(start) && now.isBefore(end);
}

/// Product defaults when stored times are missing/invalid.
const TimeOfDay kDefaultMorningStart = TimeOfDay(hour: 7, minute: 0);
const TimeOfDay kDefaultEveningStart = TimeOfDay(hour: 21, minute: 0);

/// Minimum length of each window (morning and evening).
const Duration kMinRoutineWindowGap = Duration(hours: 4);

String formatWindowDateKey(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

String buildWindowKey(DateTime windowStart, RoutineWindowSlot slot) {
  final suffix = slot == RoutineWindowSlot.morning ? 'am' : 'pm';
  return '${formatWindowDateKey(windowStart)}$suffix';
}

/// Minutes from [a] to [b] on a 24h clock (always positive, wrapping).
int minutesBetweenTod(TimeOfDay a, TimeOfDay b) {
  final aMin = a.hour * 60 + a.minute;
  final bMin = b.hour * 60 + b.minute;
  final diff = bMin - aMin;
  return diff >= 0 ? diff : diff + 24 * 60;
}

/// True when both windows are at least [kMinRoutineWindowGap].
bool isValidRoutineWindowPair(TimeOfDay morning, TimeOfDay evening) {
  final morningLen = minutesBetweenTod(morning, evening);
  final eveningLen = minutesBetweenTod(evening, morning);
  const minM = 4 * 60;
  return morningLen >= minM && eveningLen >= minM;
}

/// Sanitize stored times; invalid/missing → product defaults.
TimeOfDay sanitizeRoutineTime(TimeOfDay? value, TimeOfDay fallback) {
  if (value == null) {
    return fallback;
  }
  if (value.hour < 0 || value.hour > 23 || value.minute < 0 || value.minute > 59) {
    return fallback;
  }
  return value;
}

(TimeOfDay, TimeOfDay) resolveRoutineTimes({
  TimeOfDay? morning,
  TimeOfDay? evening,
}) {
  final m = sanitizeRoutineTime(morning, kDefaultMorningStart);
  final e = sanitizeRoutineTime(evening, kDefaultEveningStart);
  if (!isValidRoutineWindowPair(m, e)) {
    return (kDefaultMorningStart, kDefaultEveningStart);
  }
  return (m, e);
}

DateTime _atTod(DateTime day, TimeOfDay tod) =>
    DateTime(day.year, day.month, day.day, tod.hour, tod.minute);

/// Next/previous calendar day via DateTime field overflow (DST-safe).
DateTime _calendarDayOffset(DateTime day, int dayDelta) =>
    DateTime(day.year, day.month, day.day + dayDelta);

/// Current active window at [now] for the given reminder times.
RoutineWindow currentWindow(
  DateTime now, {
  TimeOfDay? morningStart,
  TimeOfDay? eveningStart,
}) {
  final (morning, evening) = resolveRoutineTimes(
    morning: morningStart,
    evening: eveningStart,
  );

  final today = DateTime(now.year, now.month, now.day);
  final morningToday = _atTod(today, morning);
  final eveningToday = _atTod(today, evening);

  if (!now.isBefore(morningToday) && now.isBefore(eveningToday)) {
    return RoutineWindow(
      slot: RoutineWindowSlot.morning,
      start: morningToday,
      end: eveningToday,
      windowKey: buildWindowKey(morningToday, RoutineWindowSlot.morning),
    );
  }

  // Evening: [eveningToday, nextMorning) or still in last night's evening.
  if (!now.isBefore(eveningToday)) {
    final nextMorning = _atTod(_calendarDayOffset(today, 1), morning);
    return RoutineWindow(
      slot: RoutineWindowSlot.evening,
      start: eveningToday,
      end: nextMorning,
      windowKey: buildWindowKey(eveningToday, RoutineWindowSlot.evening),
    );
  }

  // Before today's morning → evening that started yesterday.
  final yesterday = _calendarDayOffset(today, -1);
  final eveningYesterday = _atTod(yesterday, evening);
  return RoutineWindow(
    slot: RoutineWindowSlot.evening,
    start: eveningYesterday,
    end: morningToday,
    windowKey: buildWindowKey(eveningYesterday, RoutineWindowSlot.evening),
  );
}

/// Window for a specific slot that contains [now], or the upcoming/current
/// instance of that slot (for inactive "starts at" display).
RoutineWindow windowForSlot(
  DateTime now,
  RoutineWindowSlot slot, {
  TimeOfDay? morningStart,
  TimeOfDay? eveningStart,
}) {
  final active = currentWindow(
    now,
    morningStart: morningStart,
    eveningStart: eveningStart,
  );
  if (active.slot == slot) {
    return active;
  }

  final (morning, evening) = resolveRoutineTimes(
    morning: morningStart,
    evening: eveningStart,
  );
  final today = DateTime(now.year, now.month, now.day);

  if (slot == RoutineWindowSlot.morning) {
    // Next morning start (today if still before morning, else tomorrow).
    final morningToday = _atTod(today, morning);
    final start = now.isBefore(morningToday)
        ? morningToday
        : _atTod(_calendarDayOffset(today, 1), morning);
    final endDay = DateTime(start.year, start.month, start.day);
    final end = _atTod(endDay, evening);
    return RoutineWindow(
      slot: RoutineWindowSlot.morning,
      start: start,
      end: end,
      windowKey: buildWindowKey(start, RoutineWindowSlot.morning),
    );
  }

  // Evening not active → either later today or (if in morning) tonight.
  final eveningToday = _atTod(today, evening);
  final start = !now.isBefore(eveningToday)
      ? _atTod(_calendarDayOffset(today, 1), evening)
      : eveningToday;
  final startDay = DateTime(start.year, start.month, start.day);
  final nextMorning = _atTod(_calendarDayOffset(startDay, 1), morning);
  return RoutineWindow(
    slot: RoutineWindowSlot.evening,
    start: start,
    end: nextMorning,
    windowKey: buildWindowKey(start, RoutineWindowSlot.evening),
  );
}

/// Instant when the active window ends (next boundary).
DateTime nextBoundary(
  DateTime now, {
  TimeOfDay? morningStart,
  TimeOfDay? eveningStart,
}) {
  return currentWindow(
    now,
    morningStart: morningStart,
    eveningStart: eveningStart,
  ).end;
}

/// Map legacy storage slot (`morning`/`evening`) + calendar day ↔ windowKey.
String windowKeyFromLegacy({required String day, required String slot}) {
  final suffix = slot == 'evening' || slot == 'pm' ? 'pm' : 'am';
  return '$day$suffix';
}

(String day, String slot) legacyFromWindowKey(String windowKey) {
  final day = windowKey.substring(0, 10);
  final isPm = windowKey.endsWith('pm');
  return (day, isPm ? 'evening' : 'morning');
}
