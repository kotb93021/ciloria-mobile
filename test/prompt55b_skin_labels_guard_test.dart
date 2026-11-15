// PROMPT 55B — the scan report never labels her skin (oily / dry /
// combination / normal skin, البشرة الدهنية / الجافة / المختلطة / العادية).
// Scope: strings used ON THE SCAN REPORT (scanTemplate*, scanVerdict*,
// scanNatural*, scanCiloria*, personal-note strings) — NOT skinTypeLabel() /
// skinTypeShort(), which profile screens still use.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/utils/personal_note.dart';
import 'package:nadara_mobile/utils/scan_copy_templates.dart';

final _enLabels = RegExp(
  r'\b(?:oily|dry|combination|combo|normal)(?:\s*(?:/|,|&|and|or)\s*'
  r'(?:oily|dry|combination|combo|normal))*[\s-]+skin\b',
  caseSensitive: false,
);
final _arLabels = RegExp(
  r'(?:البشرة|بشرتك|بشرة|للبشرة)\s+(?:ال)?(?:دهنية|جافة|مختلطة|عادية|مركبة)'
  r'|(?:البشرة|للبشرة)\s+ال(?:دهنية|جافة|مختلطة|عادية)',
);

void _expectNoLabel(String s, {String? reason}) {
  expect(_enLabels.hasMatch(s), isFalse, reason: '$reason: $s');
  expect(_arLabels.hasMatch(s), isFalse, reason: '$reason: $s');
  expect(containsSkinTypeLabel(s), isFalse, reason: '$reason: $s');
}

ScanAnalysisResult _result({
  int score = 8,
  bool skinOk = true,
  List<HarmfulIngredient> harmful = const [],
  String verdict = '',
  String tip = '',
}) => ScanAnalysisResult(
  scanId: 1,
  compatibilityScore: score / 10,
  safetyScore: score,
  skinTypeCompatibility: skinOk,
  harmfulIngredients: harmful,
  medicalVerdict: verdict,
  recommendedAlternatives: const [],
  fromCache: false,
  naturalTip: tip,
);

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    final l10n = AppLocalizations(locale);
    final lang = locale.languageCode;

    group('report strings ($lang)', () {
      test('scanTemplate* / scanVerdict* / scanNatural* / scanCiloria*', () {
        final strings = <String>[
          l10n.scanVerdictSafe,
          l10n.scanVerdictUnsafe,
          l10n.scanNaturalTipTitle,
          l10n.scanCiloriaVerdictTitle,
          l10n.scanPersonalNoteTitle,
          l10n.scanAvoidTitle,
          l10n.scanHarmfulTitle,
          l10n.scanNoHarmful,
          l10n.scanTemplateNaturalTipSafe,
          l10n.scanTemplateNaturalTipCaution,
          l10n.scanTemplateNaturalTipDrying,
          l10n.scanTemplateNaturalTipFragrance,
          l10n.scanTemplateNaturalTipComedogenic,
          l10n.scanPersonalTriggerMatch('Parfum'),
          for (final k in ['best_overall', 'best_value', 'best_budget', 'x'])
            l10n.scanTemplateAltReason(k),
          for (var s = 0; s <= 10; s++) ...[
            l10n.scanTemplateVerdictSafe(s),
            l10n.scanTemplateVerdictMismatch(s),
            for (var n = 0; n < 15; n++) ...[
              l10n.scanTemplateVerdictFlags(s, n, 'Parfum'),
              l10n.scanTemplateVerdictMismatchAndFlags(s, n, 'Parfum'),
            ],
          ],
        ];
        for (final s in strings) {
          _expectNoLabel(s, reason: 'l10n ($lang)');
          expect(s.contains('آمن'), isFalse);
          expect(s.toLowerCase().contains('safe'), isFalse);
        }
      });

      test('mismatch reads "isn\'t a match for your skin"', () {
        final needle = lang == 'ar'
            ? 'مش متوافق مع بشرتك'
            : "isn't a match for your skin";
        expect(l10n.scanTemplateVerdictMismatch(4), contains(needle));
        expect(
          l10n.scanTemplateVerdictMismatchAndFlags(4, 2, 'Parfum'),
          contains(needle),
        );
      });

      test('natural tip after a fragrance loses the label', () {
        final tip = l10n.scanTemplateNaturalTipFragrance;
        expect(
          tip,
          lang == 'ar'
              ? startsWith('لبشرتك بعد مكوّن معطر/مهيج')
              : startsWith('For your skin after a fragrance/irritant: soothe'),
        );
      });

      test(
        'ScanCopyTemplates never emits a label, whatever the profile type',
        () {
          for (final skinType in ['oily', 'dry', 'combination', 'normal', '']) {
            for (final r in [
              _result(),
              _result(skinOk: false),
              _result(score: 3),
              _result(
                score: 4,
                harmful: const [
                  HarmfulIngredient(name: 'Parfum', reason: 'fragrance'),
                ],
              ),
              _result(
                skinOk: false,
                harmful: const [
                  HarmfulIngredient(name: 'Alcohol Denat', reason: 'drying'),
                ],
              ),
              _result(
                score: 5,
                harmful: const [
                  HarmfulIngredient(
                    name: 'Isopropyl Myristate',
                    reason: 'comedogenic',
                  ),
                ],
              ),
            ]) {
              _expectNoLabel(
                ScanCopyTemplates.verdictText(l10n, r, skinType: skinType),
                reason: 'verdict $skinType',
              );
              _expectNoLabel(
                ScanCopyTemplates.naturalTip(l10n, r, skinType: skinType),
                reason: 'tip $skinType',
              );
            }
          }
        },
      );

      test('personal-note fallbacks carry no label', () {
        for (final s in [
          fallbackPersonalNote(l10n, passed: true),
          fallbackPersonalNote(l10n, passed: false),
          fallbackPersonalNote(l10n, passed: false, ingredient: 'Parfum'),
          fallbackPersonalNote(
            l10n,
            passed: false,
            ingredient: 'Parfum',
            personalTrigger: true,
          ),
        ]) {
          _expectNoLabel(s, reason: 'note ($lang)');
        }
      });
    });
  }

  group('guard actually detects labels', () {
    test('EN + AR label samples are caught', () {
      for (final s in [
        'Great for oily skin',
        'not suitable for Dry Skin.',
        'combination skin types',
        'normal skin',
        'للبشرة الدهنية',
        'البشرة الجافة',
        'بشرتك المختلطة',
        'البشرة العادية',
      ]) {
        expect(
          _enLabels.hasMatch(s) || _arLabels.hasMatch(s),
          isTrue,
          reason: s,
        );
      }
    });

    test('profile-screen labels are NOT in scope and still work', () {
      final en = AppLocalizations(const Locale('en'));
      expect(en.skinTypeShort('oily'), isNotEmpty);
    });
  });

  group('cached verdict / tip are neutralized client-side', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));

    test('EN cached verdict with a label', () {
      final r = _result(
        verdict: 'This formula is not suitable for oily skin. Skip it.',
        tip: 'For dry skin after a drying ingredient: use aloe.',
      );
      final verdict = ScanCopyTemplates.verdictText(en, r);
      final tip = ScanCopyTemplates.naturalTip(en, r);
      expect(verdict, contains("isn't a match for your skin"));
      expect(tip, contains('your skin'));
      _expectNoLabel(verdict);
      _expectNoLabel(tip);
    });

    test('AR cached verdict with a label', () {
      final r = _result(
        verdict: 'التركيبة مش مناسبة للبشرة الدهنية.',
        tip: 'لمسة لطيفة للبشرة الجافة: ماء ورد.',
      );
      final verdict = ScanCopyTemplates.verdictText(ar, r);
      final tip = ScanCopyTemplates.naturalTip(ar, r);
      expect(verdict, contains('لبشرتك'));
      expect(tip, contains('لبشرتك'));
      _expectNoLabel(verdict);
      _expectNoLabel(tip);
    });

    test('product names are untouched (neutralizer is for prose only)', () {
      expect(neutralizeSkinTypeLabels('Cream', arabic: false), 'Cream');
    });
  });
}
