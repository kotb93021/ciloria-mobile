import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/utils/clinic_maps_uri.dart';
import 'package:nadara_mobile/utils/routine_safety_status.dart';
import 'package:nadara_mobile/utils/routine_windows.dart';

void main() {
  group('deriveRoutineSafetyChipState', () {
    test('grey when fewer than 2 products', () {
      expect(
        deriveRoutineSafetyChipState(
          knownProductCount: 1,
          actionableTipCount: 3,
          hasIrritationFinding: true,
        ),
        RoutineSafetyChipState.grey,
      );
    });

    test('calm when enough products and no tips/irritation', () {
      expect(
        deriveRoutineSafetyChipState(
          knownProductCount: 2,
          actionableTipCount: 0,
          hasIrritationFinding: false,
        ),
        RoutineSafetyChipState.calm,
      );
    });

    test('amber when tips present', () {
      expect(
        deriveRoutineSafetyChipState(
          knownProductCount: 3,
          actionableTipCount: 2,
          hasIrritationFinding: false,
        ),
        RoutineSafetyChipState.amber,
      );
    });

    test('amberRed wins over amber when irritation finding exists', () {
      expect(
        deriveRoutineSafetyChipState(
          knownProductCount: 3,
          actionableTipCount: 2,
          hasIrritationFinding: true,
        ),
        RoutineSafetyChipState.amberRed,
      );
    });
  });

  group('clinic maps URI', () {
    test('Android geo URI', () {
      final uri = buildDermatologyClinicMapsUri(isArabic: true, isIos: false);
      expect(uri.scheme, 'geo');
      expect(uri.toString(), contains('q='));
      expect(uri.toString(), contains(Uri.encodeComponent('عيادات جلدية قريبة')));
    });

    test('iOS Apple Maps URI', () {
      final uri = buildDermatologyClinicMapsUri(isArabic: false, isIos: true);
      expect(uri.scheme, 'https');
      expect(uri.host, 'maps.apple.com');
      expect(uri.queryParameters['q'], 'dermatology clinics near me');
    });
  });

  group('comfort gating uses window date', () {
    test('evening after midnight keeps previous dateKey', () {
      final morning = const TimeOfDay(hour: 7, minute: 0);
      final evening = const TimeOfDay(hour: 21, minute: 0);
      // 01:00 next calendar day → still previous evening window.
      final now = DateTime(2026, 10, 27, 1, 0);
      final window = currentWindow(
        now,
        morningStart: morning,
        eveningStart: evening,
      );
      expect(window.slot, RoutineWindowSlot.evening);
      expect(window.dateKey, '2026-10-26');
      expect(window.windowKey, '2026-10-26pm');
    });
  });
}
