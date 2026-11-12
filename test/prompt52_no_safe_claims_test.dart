import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';

/// PROMPT 52 — the app never says a product is safe.
///
/// Scans every string literal in the l10n catalog for safety-claim words.
/// Hits are only allowed for keys listed below, each with a reason.
final _forbidden = RegExp(
  r'\bsafe(ly|ty)?\b|\bunsafe\b|harmless|zero risk|risk-free|no risk|'
  r'آمن|آمنة|آمنين|الأمان|أمان|مفيش خطر|بدون خطر',
  caseSensitive: false,
);

const Map<String, String> _allowlist = {
  'homeVerifyEmailBanner': 'data security: keeping her account safe',
  'subscriptionVipF2': 'feature name ("safety alerts"), not a product claim',
  'routineSafetyTitle': 'feature name of the Routine Safety hub',
  'routineSafetyProfileEntry': 'feature name of the Routine Safety hub',
  'chatAskAboutSafetyHub': 'feature name of the Routine Safety hub',
  'chatContextSafetyHubLabel': 'feature name of the Routine Safety hub',
  'chatContextGreetingFallback': 'feature name of the Routine Safety hub',
};

Map<String, List<String>> _hitsByKey() {
  final lines = File('lib/l10n/app_localizations.dart').readAsLinesSync();
  final keyRe = RegExp(r'^\s*(?:String|List<String>)\s+(?:get\s+)?(\w+)');
  final literalRe = RegExp(r'''('([^'\\]|\\.)*')|("([^"\\]|\\.)*")''');
  var key = '<top>';
  final hits = <String, List<String>>{};
  for (final line in lines) {
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//')) continue;
    final k = keyRe.firstMatch(line);
    if (k != null) key = k.group(1)!;
    for (final lit in literalRe.allMatches(line)) {
      final text = lit.group(0)!;
      if (_forbidden.hasMatch(text)) {
        hits.putIfAbsent(key, () => []).add(text);
      }
    }
  }
  return hits;
}

void main() {
  test('l10n catalog: no safety claims outside the allowlist', () {
    final hits = _hitsByKey();
    final unexpected = {
      for (final e in hits.entries)
        if (!_allowlist.containsKey(e.key)) e.key: e.value,
    };
    expect(unexpected, isEmpty);
  });

  test('allowlist entries are still needed (no stale entries)', () {
    final hits = _hitsByKey();
    for (final key in _allowlist.keys) {
      expect(hits.containsKey(key), isTrue, reason: 'stale allowlist: $key');
    }
  });

  final ar = AppLocalizations(const Locale('ar'));
  final en = AppLocalizations(const Locale('en'));

  test('approved verdict wording', () {
    expect(ar.scanVerdictSafe, '🟢 عدّت الفحص');
    expect(en.scanVerdictSafe, '🟢 Passed the check');
    expect(ar.scanSafetyScore(8), 'درجة الفحص: 8 / 10');
    expect(en.scanSafetyScore(8), 'Check score: 8 / 10');
  });

  testWidgets('verdict box renders approved wording, never safe',
      (tester) async {
    for (final l10n in [ar, en]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Text(l10n.scanVerdictSafe),
                Text(l10n.scanSafetyScore(9)),
              ],
            ),
          ),
        ),
      );
      for (final t in [l10n.scanVerdictSafe, l10n.scanSafetyScore(9)]) {
        expect(find.text(t), findsOneWidget);
        expect(_forbidden.hasMatch(t), isFalse, reason: t);
      }
    }
  });
}
