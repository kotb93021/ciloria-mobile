import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/utils/app_languages.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  test('core getters have non-empty ar + en; en has no Arabic', () {
    final ar = AppLocalizations(const Locale('ar'));
    final en = AppLocalizations(const Locale('en'));

    void check(String Function(AppLocalizations) pick, String label) {
      expect(pick(ar).trim(), isNotEmpty, reason: 'ar $label');
      expect(pick(en).trim(), isNotEmpty, reason: 'en $label');
      expect(_arabic.hasMatch(pick(en)), isFalse, reason: 'en $label has Arabic');
    }

    check((l) => l.appName, 'appName');
    check((l) => l.myPointsTitle, 'myPointsTitle');
    check((l) => l.rewardsTitle, 'rewardsTitle');
    check((l) => l.pointsUnit, 'pointsUnit');
    check((l) => l.languageComingSoon, 'languageComingSoon');
    check((l) => l.rewardsPreparing, 'rewardsPreparing');
    check((l) => l.pointsMissionsToday, 'pointsMissionsToday');
    check((l) => l.notifDailyTipTitle, 'notifDailyTipTitle');
    check((l) => l.weatherActionUsualRoutine, 'weatherActionUsualRoutine');
    check((l) => l.conflictGuidanceFooter, 'conflictGuidanceFooter');
    check((l) => l.pointsMissionLabel('scan_daily'), 'mission scan_daily');
    check((l) => l.pointsLedgerLabel('first_scan'), 'ledger first_scan');
  });

  test('non-ar locales fall back to English copy (not Arabic)', () {
    final fr = AppLocalizations(const Locale('fr'));
    expect(fr.isArabic, isFalse);
    expect(fr.appName, 'Ciloria');
    expect(_arabic.hasMatch(fr.myPointsTitle), isFalse);
  });

  test('language picker native Arabic name is allowlisted native script', () {
    final ar = kAppLanguages.firstWhere((l) => l.code == 'ar');
    expect(_arabic.hasMatch(ar.nativeName), isTrue);
  });
}
