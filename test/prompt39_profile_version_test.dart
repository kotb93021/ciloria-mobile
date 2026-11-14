import 'dart:io';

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

  test('profileAppVersionLabel formats 1.1.0 build 13', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(
      en.profileAppVersionLabel('1.1.0', '13'),
      'Ciloria 1.1.0 (build 13)',
    );
    expect(ar.profileAppVersionLabel('1.1.0', '13'), contains('1.1.0'));
    expect(ar.profileAppVersionLabel('1.1.0', '13'), contains('13'));
    expect(ar.profileAppVersionLabel('1.1.0', '13'), contains('سيلوريا'));
  });

  test('pubspec version is 1.1.0+13 (footer shows build 13)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final line = RegExp(r'^version:\s*(\S+)', multiLine: true)
        .firstMatch(pubspec)
        ?.group(1);
    expect(line, '1.1.0+13');
  });
}
