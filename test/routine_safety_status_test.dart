import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/utils/clinic_maps_launcher.dart';
import 'package:nadara_mobile/utils/clinic_maps_uri.dart';
import 'package:nadara_mobile/utils/routine_safety_status.dart';
import 'package:nadara_mobile/utils/routine_windows.dart';
import 'package:url_launcher/url_launcher.dart';

final _ar = AppLocalizations(const Locale('ar'));
final _en = AppLocalizations(const Locale('en'));

void main() {
  group('deriveRoutineSafetyChipState', () {
    test('grey when checked_count < 2', () {
      expect(
        deriveRoutineSafetyChipState(
          checkedCount: 1,
          actionableTipCount: 3,
          hasIrritationFinding: true,
        ),
        RoutineSafetyChipState.grey,
      );
    });

    test('grey from API fixture with checked_count 0', () {
      expect(
        deriveRoutineSafetyChipState(
          checkedCount: 0,
          actionableTipCount: 0,
          hasIrritationFinding: false,
        ),
        RoutineSafetyChipState.grey,
      );
    });

    test('calm when checked_count ≥ 2 and no tips/irritation', () {
      expect(
        deriveRoutineSafetyChipState(
          checkedCount: 2,
          actionableTipCount: 0,
          hasIrritationFinding: false,
        ),
        RoutineSafetyChipState.calm,
      );
    });

    test('amber when tips present', () {
      expect(
        deriveRoutineSafetyChipState(
          checkedCount: 3,
          actionableTipCount: 2,
          hasIrritationFinding: false,
        ),
        RoutineSafetyChipState.amber,
      );
    });

    test('amberRed wins over amber when irritation finding exists', () {
      expect(
        deriveRoutineSafetyChipState(
          checkedCount: 3,
          actionableTipCount: 2,
          hasIrritationFinding: true,
        ),
        RoutineSafetyChipState.amberRed,
      );
    });
  });

  group('clinic maps URI', () {
    test('Android geo URI', () {
      final uri = buildDermatologyClinicMapsUri(l10n: _ar, isIos: false);
      expect(uri.scheme, 'geo');
      expect(uri.toString(), contains('q='));
      expect(uri.toString(), contains(Uri.encodeComponent('عيادات جلدية قريبة')));
    });

    test('iOS Apple Maps URI', () {
      final uri = buildDermatologyClinicMapsUri(l10n: _en, isIos: true);
      expect(uri.scheme, 'https');
      expect(uri.host, 'maps.apple.com');
      expect(uri.queryParameters['q'], 'dermatology clinics near me');
    });

    test('Google Maps HTTPS fallback URI', () {
      final uri = googleMapsSearchUri(l10n: _en);
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/search/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], 'dermatology clinics near me');
    });
  });

  group('clinic maps launch fallback chain', () {
    test('Android: geo success — no HTTPS fallback', () async {
      final launched = <Uri>[];
      final ok = await openDermatologyClinicMaps(
        l10n: _ar,
        isIos: false,
        launcher: (uri, {LaunchMode mode = LaunchMode.platformDefault}) async {
          launched.add(uri);
          return true;
        },
      );
      expect(ok, isTrue);
      expect(launched, hasLength(1));
      expect(launched.first.scheme, 'geo');
    });

    test('Android: geo fails → Google Maps HTTPS', () async {
      final launched = <Uri>[];
      final ok = await openDermatologyClinicMaps(
        l10n: _en,
        isIos: false,
        launcher: (uri, {LaunchMode mode = LaunchMode.platformDefault}) async {
          launched.add(uri);
          return uri.scheme == 'https';
        },
      );
      expect(ok, isTrue);
      expect(launched, hasLength(2));
      expect(launched[0].scheme, 'geo');
      expect(launched[1].host, 'www.google.com');
    });

    test('Android: both fail → false (caller shows snackbar)', () async {
      final ok = await openDermatologyClinicMaps(
        l10n: _ar,
        isIos: false,
        launcher: (uri, {LaunchMode mode = LaunchMode.platformDefault}) async =>
            false,
      );
      expect(ok, isFalse);
    });

    test('iOS: Apple Maps only — no Google fallback', () async {
      final launched = <Uri>[];
      final ok = await openDermatologyClinicMaps(
        l10n: _en,
        isIos: true,
        launcher: (uri, {LaunchMode mode = LaunchMode.platformDefault}) async {
          launched.add(uri);
          return false;
        },
      );
      expect(ok, isFalse);
      expect(launched, hasLength(1));
      expect(launched.first.host, 'maps.apple.com');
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
