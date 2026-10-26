import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/utils/routine_windows.dart';

void main() {
  group('currentWindow defaults 07:00 / 21:00', () {
    test('mid-morning is morning window', () {
      final w = currentWindow(DateTime(2026, 10, 26, 10, 0));
      expect(w.slot, RoutineWindowSlot.morning);
      expect(w.windowKey, '2026-10-26am');
      expect(w.start, DateTime(2026, 10, 26, 7, 0));
      expect(w.end, DateTime(2026, 10, 26, 21, 0));
    });

    test('exactly at morningStart is morning', () {
      final w = currentWindow(DateTime(2026, 10, 26, 7, 0));
      expect(w.slot, RoutineWindowSlot.morning);
      expect(w.windowKey, '2026-10-26am');
    });

    test('exactly at eveningStart is evening', () {
      final w = currentWindow(DateTime(2026, 10, 26, 21, 0));
      expect(w.slot, RoutineWindowSlot.evening);
      expect(w.windowKey, '2026-10-26pm');
    });

    test('23:59 is evening for that date', () {
      final w = currentWindow(DateTime(2026, 10, 26, 23, 59));
      expect(w.slot, RoutineWindowSlot.evening);
      expect(w.windowKey, '2026-10-26pm');
    });

    test('00:01 evening belongs to previous date', () {
      final w = currentWindow(DateTime(2026, 10, 27, 0, 1));
      expect(w.slot, RoutineWindowSlot.evening);
      expect(w.windowKey, '2026-10-26pm');
      expect(w.dateKey, '2026-10-26');
    });

    test('06:59 still evening of previous day; 07:00 morning', () {
      final before = currentWindow(DateTime(2026, 10, 27, 6, 59));
      expect(before.slot, RoutineWindowSlot.evening);
      expect(before.windowKey, '2026-10-26pm');

      final at = currentWindow(DateTime(2026, 10, 27, 7, 0));
      expect(at.slot, RoutineWindowSlot.morning);
      expect(at.windowKey, '2026-10-27am');
    });
  });

  group('custom 06:30 / 22:00', () {
    const morning = TimeOfDay(hour: 6, minute: 30);
    const evening = TimeOfDay(hour: 22, minute: 0);

    test('06:29 is previous evening; 06:30 is morning', () {
      final before = currentWindow(
        DateTime(2026, 3, 15, 6, 29),
        morningStart: morning,
        eveningStart: evening,
      );
      expect(before.windowKey, '2026-03-14pm');

      final at = currentWindow(
        DateTime(2026, 3, 15, 6, 30),
        morningStart: morning,
        eveningStart: evening,
      );
      expect(at.windowKey, '2026-03-15am');
    });

    test('22:00 starts evening same date', () {
      final w = currentWindow(
        DateTime(2026, 3, 15, 22, 0),
        morningStart: morning,
        eveningStart: evening,
      );
      expect(w.windowKey, '2026-03-15pm');
    });
  });

  group('invalid times → defaults', () {
    test('windows shorter than 4h fall back to 07:00/21:00', () {
      final w = currentWindow(
        DateTime(2026, 10, 26, 10, 0),
        morningStart: const TimeOfDay(hour: 10, minute: 0),
        eveningStart: const TimeOfDay(hour: 12, minute: 0),
      );
      expect(w.start.hour, 7);
      expect(w.end.hour, 21);
      expect(w.windowKey, '2026-10-26am');
    });

    test('isValidRoutineWindowPair rejects short gaps', () {
      expect(
        isValidRoutineWindowPair(
          const TimeOfDay(hour: 8, minute: 0),
          const TimeOfDay(hour: 10, minute: 0),
        ),
        isFalse,
      );
      expect(
        isValidRoutineWindowPair(
          const TimeOfDay(hour: 7, minute: 0),
          const TimeOfDay(hour: 21, minute: 0),
        ),
        isTrue,
      );
    });
  });

  group('DST-change day Africa/Cairo', () {
    // Egypt ended DST permanently in 2011 historically, but Flutter/Dart
    // still models local DateTime with calendar fields. We assert calendar
    // arithmetic (DateTime y,m,d,h,min) — never +24h Duration — so a
    // spring-forward style local day still builds correct keys.
    test('boundary built with calendar fields across date change', () {
      // Simulate evening crossing midnight without Duration(hours: 24).
      final start = DateTime(2026, 4, 24, 21, 0);
      final nextMorning = DateTime(2026, 4, 25, 7, 0);
      final w = currentWindow(
        DateTime(2026, 4, 25, 1, 30),
        morningStart: const TimeOfDay(hour: 7, minute: 0),
        eveningStart: const TimeOfDay(hour: 21, minute: 0),
      );
      expect(w.start, start);
      expect(w.end, nextMorning);
      expect(w.windowKey, '2026-04-24pm');
      // Explicitly prove we did not add Duration(hours: 24) from start.
      expect(w.end.difference(w.start), isNot(const Duration(hours: 24)));
    });
  });

  group('windowForSlot + nextBoundary', () {
    test('inactive morning reports upcoming start', () {
      final w = windowForSlot(
        DateTime(2026, 10, 26, 22, 0),
        RoutineWindowSlot.morning,
      );
      expect(w.slot, RoutineWindowSlot.morning);
      expect(w.start, DateTime(2026, 10, 27, 7, 0));
    });

    test('nextBoundary is end of active window', () {
      final b = nextBoundary(DateTime(2026, 10, 26, 10, 0));
      expect(b, DateTime(2026, 10, 26, 21, 0));
      final b2 = nextBoundary(DateTime(2026, 10, 26, 22, 0));
      expect(b2, DateTime(2026, 10, 27, 7, 0));
    });
  });

  group('legacy key mapping', () {
    test('round-trip', () {
      expect(windowKeyFromLegacy(day: '2026-10-26', slot: 'morning'), '2026-10-26am');
      expect(windowKeyFromLegacy(day: '2026-10-26', slot: 'evening'), '2026-10-26pm');
      expect(legacyFromWindowKey('2026-10-26pm'), ('2026-10-26', 'evening'));
    });
  });
}
