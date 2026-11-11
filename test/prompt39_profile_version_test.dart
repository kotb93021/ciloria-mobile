import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';

void main() {
  test('profileAppVersionLabel formats en and ar', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.profileAppVersionLabel('1.1.0', '11'), 'Ciloria 1.1.0 (build 11)');
    expect(ar.profileAppVersionLabel('1.1.0', '11'), contains('1.1.0'));
    expect(ar.profileAppVersionLabel('1.1.0', '11'), contains('11'));
    expect(ar.profileAppVersionLabel('1.1.0', '11'), contains('سيلوريا'));
  });

  test('profileAppVersionLabel formats 1.1.0 build 12', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(
      en.profileAppVersionLabel('1.1.0', '12'),
      'Ciloria 1.1.0 (build 12)',
    );
    expect(ar.profileAppVersionLabel('1.1.0', '12'), contains('1.1.0'));
    expect(ar.profileAppVersionLabel('1.1.0', '12'), contains('12'));
    expect(ar.profileAppVersionLabel('1.1.0', '12'), contains('سيلوريا'));
  });
}
