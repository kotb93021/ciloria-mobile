// PROMPT 55A — sensitivity mode/triggers: models, payloads, scan parsing,
// the single pass rule, and copy guards.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/models/sensitivity_choice.dart';
import 'package:nadara_mobile/models/skin_profile.dart';
import 'package:nadara_mobile/utils/scan_check.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

/// «آمن» family + English safe family (same spirit as PROMPT 52 guard).
final _safeClaim = RegExp(
  r'\bsafe(ly|ty)?\b|\bunsafe\b|harmless|آمن|آمنة|آمنين|الأمان|أمان',
  caseSensitive: false,
);

final _professionWord = RegExp(
  r'pharmacist|pharmacy|doctor|dermatologist|physician|\bnurse\b|'
  r'صيدل|دكتور|طبيب|أخصائي|اخصائي|ممرض|استشاري',
  caseSensitive: false,
);

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/contract/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final ar = AppLocalizations(const Locale('ar'));
  final en = AppLocalizations(const Locale('en'));

  group('sensitivity helpers', () {
    test('exactly 5 trigger codes in the prompt order', () {
      expect(kSensitivityTriggerCodes, [
        'fragrance',
        'vitamin_c',
        'retinoids',
        'acids',
        'essential_oils',
      ]);
    });

    test('quiz maps to all / none only (high => all, else => none)', () {
      expect(sensitivityModeFromQuizLevel('high'), 'all');
      expect(sensitivityModeFromQuizLevel('HIGH'), 'all');
      expect(sensitivityModeFromQuizLevel('sensitive'), 'all');
      expect(sensitivityModeFromQuizLevel('medium'), 'none');
      expect(sensitivityModeFromQuizLevel('low'), 'none');
      expect(sensitivityModeFromQuizLevel(null), 'none');
      expect(sensitivityModeFromQuizLevel('specific'), isNot('specific'));
    });

    test('legacy level derived: all => high, else => low', () {
      expect(legacySensitivityLevelForMode('all'), 'high');
      expect(legacySensitivityLevelForMode('none'), 'low');
      expect(legacySensitivityLevelForMode('specific'), 'low');
    });

    test('payload: specific keeps triggers (canonical order), others clear',
        () {
      final specific = sensitivityPayload(
        mode: 'specific',
        triggers: ['essential_oils', 'bogus', 'fragrance', 'fragrance'],
      );
      expect(specific, {
        'sensitivity_mode': 'specific',
        'sensitivity_triggers': ['fragrance', 'essential_oils'],
        'sensitivity_level': 'low',
      });
      final all = sensitivityPayload(mode: 'all', triggers: ['fragrance']);
      expect(all['sensitivity_triggers'], isEmpty);
      expect(all['sensitivity_level'], 'high');
      final none = sensitivityPayload(mode: 'none', triggers: ['acids']);
      expect(none['sensitivity_triggers'], isEmpty);
      expect(none['sensitivity_level'], 'low');
    });

    test('profile read: new fields win, legacy fallback otherwise', () {
      expect(
        sensitivityModeFromProfile({
          'sensitivity_mode': 'specific',
          'sensitivity_level': 'high',
        }),
        'specific',
      );
      expect(
        sensitivityModeFromProfile({'sensitivity_level': 'high'}),
        'all',
      );
      expect(
        sensitivityModeFromProfile({'sensitivity_level': 'low'}),
        'none',
      );
      expect(
        sensitivityModeFromProfile({
          'sensitivity_mode': 'weird',
          'sensitivity_level': 'high',
        }),
        'all',
      );
      expect(sensitivityModeFromProfile({'skin_type': 'oily'}), isNull);
      expect(sensitivityModeFromProfile(null), isNull);
      expect(
        sensitivityTriggersFromProfile({
          'sensitivity_mode': 'specific',
          'sensitivity_triggers': ['retinoids', 'x', 'fragrance'],
        }),
        ['fragrance', 'retinoids'],
      );
      expect(
        sensitivityTriggersFromProfile({
          'sensitivity_mode': 'all',
          'sensitivity_triggers': ['fragrance'],
        }),
        isEmpty,
      );
    });

    test('SkinProfile parses mode + triggers and stays backward compatible',
        () {
      final p = SkinProfile.fromJson({
        'user_id': 1,
        'skin_type': 'oily',
        'sensitivity_level': 'low',
        'sensitivity_mode': 'specific',
        'sensitivity_triggers': ['vitamin_c'],
      });
      expect(p.sensitivityMode, 'specific');
      expect(p.sensitivityTriggers, ['vitamin_c']);
      expect(p.toJson()['sensitivity_mode'], 'specific');
      expect(p.toJson()['sensitivity_triggers'], ['vitamin_c']);

      final old = SkinProfile.fromJson({
        'skin_type': 'dry',
        'sensitivity_level': 'high',
      });
      expect(old.sensitivityMode, 'all');
      expect(old.sensitivityTriggers, isEmpty);
    });

    test('skin-attributes payload: legacy only vs new fields', () {
      expect(
        skinAttributesPayload(skinType: 'oily', sensitivityLevel: 'low'),
        {'skin_type': 'oily', 'sensitivity_level': 'low'},
      );
      expect(
        skinAttributesPayload(
          skinType: 'oily',
          sensitivityLevel: 'high',
          sensitivityMode: 'all',
          sensitivityTriggers: const [],
        ),
        {
          'skin_type': 'oily',
          'sensitivity_mode': 'all',
          'sensitivity_triggers': <String>[],
          'sensitivity_level': 'high',
        },
      );
    });
  });

  group('personal_trigger_matches parsing', () {
    test('existing +11/+12/+13 fixtures (no field) still parse, no matches', () {
      for (final name in [
        'product_scan_result_normal_en.json',
        'product_scan_result_normal_ar.json',
        'product_scan_result_normal_gated_en.json',
      ]) {
        final r = ScanAnalysisResult.fromJson(_fixture(name));
        expect(r.personalTriggerMatches, isEmpty, reason: name);
      }
    });

    test('parses [{code, ingredient}] from a fixture-derived payload', () {
      final json = _fixture('product_scan_result_normal_en.json')
        ..['personal_trigger_matches'] = [
          {'code': 'fragrance', 'ingredient': 'Parfum'},
          {'code': 'essential_oils', 'ingredient': 'Lavandula Angustifolia Oil'},
        ];
      final r = ScanAnalysisResult.fromJson(json);
      expect(r.personalTriggerMatches.map((m) => m.code), [
        'fragrance',
        'essential_oils',
      ]);
      expect(r.personalTriggerMatches.first.ingredient, 'Parfum');
    });

    test('malformed entries are dropped; null / wrong type => empty', () {
      final base = _fixture('product_scan_result_normal_en.json');
      expect(
        ScanAnalysisResult.fromJson(
          {...base, 'personal_trigger_matches': null},
        ).personalTriggerMatches,
        isEmpty,
      );
      expect(
        ScanAnalysisResult.fromJson(
          {...base, 'personal_trigger_matches': 'oops'},
        ).personalTriggerMatches,
        isEmpty,
      );
      final r = ScanAnalysisResult.fromJson({
        ...base,
        'personal_trigger_matches': [
          {'code': 'fragrance'},
          'x',
          {'code': 'acids', 'ingredient': 'Glycolic Acid'},
        ],
      });
      expect(r.personalTriggerMatches.single.ingredient, 'Glycolic Acid');
    });

    test('withGuidance keeps matches', () {
      final base = _fixture('product_scan_result_normal_en.json')
        ..['personal_trigger_matches'] = [
          {'code': 'fragrance', 'ingredient': 'Parfum'},
        ];
      final r = ScanAnalysisResult.fromJson(base);
      final g = r.withGuidance(ScanGuidance.generic(en));
      expect(g.personalTriggerMatches, hasLength(1));
    });
  });

  group('pass rule stays in ONE place', () {
    Map<String, dynamic> passingScan() =>
        _fixture('product_scan_result_normal_en.json');

    test('baseline fixture passes (score 8, nothing flagged)', () {
      final r = ScanAnalysisResult.fromJson(passingScan());
      expect(r.isSafe, isTrue);
      expect(r.checkState, ScanCheckState.passed);
    });

    test('any trigger match => not passed even with empty harmful list', () {
      final r = ScanAnalysisResult.fromJson(
        passingScan()
          ..['harmful_ingredients'] = []
          ..['personal_trigger_matches'] = [
            {'code': 'fragrance', 'ingredient': 'Parfum'},
          ],
      );
      expect(r.harmfulIngredients, isEmpty);
      expect(r.isSafe, isFalse);
      expect(r.checkState, ScanCheckState.notPassed);
    });

    test('match also listed as harmful => still not passed (no double rule)',
        () {
      final r = ScanAnalysisResult.fromJson(
        passingScan()
          ..['harmful_ingredients'] = [
            {'name': 'Parfum', 'reason': 'x'},
          ]
          ..['personal_trigger_matches'] = [
            {'code': 'fragrance', 'ingredient': 'Parfum'},
          ],
      );
      expect(r.isSafe, isFalse);
    });

    test('scanFlaggedCount does not double count overlapping lists', () {
      expect(
        scanFlaggedCount(harmfulCount: 1, personalTriggerMatchCount: 1),
        1,
      );
      expect(
        scanFlaggedCount(harmfulCount: 0, personalTriggerMatchCount: 2),
        2,
      );
      expect(
        scanFlaggedCount(harmfulCount: 3, personalTriggerMatchCount: 0),
        3,
      );
    });

    test('no-verdict tiers stay no-verdict even with matches', () {
      final r = ScanAnalysisResult.fromJson(
        passingScan()
          ..['analysis_source'] = 'identity_only'
          ..['personal_trigger_matches'] = [
            {'code': 'fragrance', 'ingredient': 'Parfum'},
          ],
      );
      expect(r.checkState, ScanCheckState.noVerdict);
    });

    test('scan history item: matches (when present) fail the check', () {
      final raw = jsonDecode(
        File('test/fixtures/contract/scan_history_list_en.json')
            .readAsStringSync(),
      ) as List;
      final first = Map<String, dynamic>.from(raw.first as Map);
      first['harmful_ingredients'] = [];
      first['safety_score'] = 9;
      first['skin_type_compatibility'] = true;
      final plain = ScanHistoryItem.fromJson(Map<String, dynamic>.from(first));
      expect(plain.isSafe, isTrue);
      first['personal_trigger_matches'] = [
        {'code': 'acids', 'ingredient': 'Glycolic Acid'},
      ];
      final flagged = ScanHistoryItem.fromJson(first);
      expect(flagged.isSafe, isFalse);
      expect(flagged.toAnalysisResult().personalTriggerMatches, hasLength(1));
    });
  });

  group('copy guards (new strings)', () {
    final arStrings = <String>[
      ar.sensitivityAllTitle,
      ar.sensitivityAllSub,
      ar.sensitivityNoneTitle,
      ar.sensitivityNoneSub,
      ar.sensitivitySpecificTitle,
      ar.sensitivitySpecificSub,
      ar.sensitivityTriggersTitle,
      ar.sensitivityTriggersSubtitle,
      for (final c in kSensitivityTriggerCodes) ar.sensitivityTriggerLabel(c),
      for (final c in kSensitivityTriggerCodes) ar.sensitivityTriggerShort(c),
      for (final m in ['all', 'none', 'specific'])
        ar.sensitivitySummary(m, kSensitivityTriggerCodes),
      ar.sensitivityEditTitle,
      ar.sensitivityEditSave,
      ar.sensitivityEditSaved,
      ar.sensitivityEditSaveFailed,
      ar.homeSensitivityCardBody,
      ar.homeSensitivityCardEdit,
      ar.homeSensitivityCardLater,
      ar.scanPersonalTriggerMatch('Parfum'),
    ];
    final enStrings = <String>[
      en.sensitivityAllTitle,
      en.sensitivityAllSub,
      en.sensitivityNoneTitle,
      en.sensitivityNoneSub,
      en.sensitivitySpecificTitle,
      en.sensitivitySpecificSub,
      en.sensitivityTriggersTitle,
      en.sensitivityTriggersSubtitle,
      for (final c in kSensitivityTriggerCodes) en.sensitivityTriggerLabel(c),
      for (final c in kSensitivityTriggerCodes) en.sensitivityTriggerShort(c),
      for (final m in ['all', 'none', 'specific'])
        en.sensitivitySummary(m, kSensitivityTriggerCodes),
      en.sensitivityEditTitle,
      en.sensitivityEditSave,
      en.sensitivityEditSaved,
      en.sensitivityEditSaveFailed,
      en.homeSensitivityCardBody,
      en.homeSensitivityCardEdit,
      en.homeSensitivityCardLater,
      en.scanPersonalTriggerMatch('Parfum'),
    ];

    test('exact approved copy (AR)', () {
      expect(ar.sensitivityAllTitle, 'أيوه، بشرتي حساسة');
      expect(ar.sensitivityAllSub, 'بتحمّر أو بتتهيّج بسهولة مع أغلب المنتجات');
      expect(ar.sensitivityNoneTitle, 'لأ، مش حساسة');
      expect(ar.sensitivityNoneSub, 'بشرتي بتتحمّل أغلب المنتجات');
      expect(ar.sensitivitySpecificTitle, 'حساسة من حاجات معيّنة بس');
      expect(ar.sensitivitySpecificSub, 'في مكوّنات أو منتجات معيّنة بتضايقني');
      expect(ar.sensitivityTriggersTitle, 'إيه اللي بيضايق بشرتك؟');
      expect(
        ar.sensitivityTriggersSubtitle,
        'اختاري كل اللي ينطبق — هنراعيه في كل فحص.',
      );
      expect(
        [for (final c in kSensitivityTriggerCodes) ar.sensitivityTriggerLabel(c)],
        [
          'العطور (Parfum / Fragrance)',
          'فيتامين C',
          'الريتينول',
          'أحماض التقشير (AHA/BHA)',
          'الزيوت العطرية',
        ],
      );
      expect(
        ar.homeSensitivityCardBody,
        'في اختيار جديد لحساسية بشرتك. لو حساسة من حاجات معيّنة بس، '
        'قولي لنا إيه هي عشان نفحص منتجاتك بدقة أكتر.',
      );
      expect(ar.homeSensitivityCardEdit, 'عدّلي اختيارك');
      expect(ar.homeSensitivityCardLater, 'مش دلوقتي');
      expect(
        ar.scanPersonalTriggerMatch('Parfum'),
        'فيه Parfum — إنتي حددتي إنه بيضايق بشرتك.',
      );
    });

    test('exact approved copy (EN)', () {
      expect(en.sensitivityAllTitle, 'Yes, my skin is sensitive');
      expect(en.sensitivityAllSub, 'I get redness or irritation easily');
      expect(en.sensitivityNoneTitle, "No, it isn't");
      expect(en.sensitivityNoneSub, 'My skin tolerates most products');
      expect(en.sensitivitySpecificTitle, 'Only to certain ingredients');
      expect(en.sensitivitySpecificSub, 'Specific ingredients bother me');
      expect(en.sensitivityTriggersTitle, 'What bothers your skin?');
      expect(
        en.sensitivityTriggersSubtitle,
        "Pick all that apply — we'll watch for them in every scan.",
      );
      expect(
        [for (final c in kSensitivityTriggerCodes) en.sensitivityTriggerLabel(c)],
        [
          'Fragrance / parfum',
          'Vitamin C',
          'Retinol',
          'Exfoliating acids (AHA/BHA)',
          'Essential oils',
        ],
      );
      expect(
        en.scanPersonalTriggerMatch('Parfum'),
        'Contains Parfum — you told us it bothers your skin.',
      );
    });

    test('never «آمن» / safe in the new strings', () {
      for (final s in [...arStrings, ...enStrings]) {
        expect(_safeClaim.hasMatch(s), isFalse, reason: s);
      }
    });

    test('never claims a profession in the new strings', () {
      for (final s in [...arStrings, ...enStrings]) {
        expect(_professionWord.hasMatch(s), isFalse, reason: s);
      }
    });

    test('EN strings contain no Arabic; AR strings are not empty', () {
      for (final s in enStrings) {
        expect(_arabic.hasMatch(s), isFalse, reason: s);
      }
      for (final s in arStrings) {
        expect(s.trim(), isNotEmpty);
      }
    });

    test('no skin-type labels leak into the new strings', () {
      final skinTypeWords = RegExp(
        r'\b(oily|dry|combination|normal)\b|دهنية|جافة|مختلطة|عادية',
        caseSensitive: false,
      );
      for (final s in [...arStrings, ...enStrings]) {
        expect(skinTypeWords.hasMatch(s), isFalse, reason: s);
      }
    });

    test('profile summary: all / none / specific', () {
      expect(en.sensitivitySummary('all', const []), 'Sensitive to most products');
      expect(en.sensitivitySummary('none', const []), 'Not sensitive');
      expect(
        en.sensitivitySummary('specific', ['fragrance', 'vitamin_c']),
        'Sensitive to: Fragrance, Vitamin C',
      );
      expect(
        ar.sensitivitySummary('specific', ['fragrance', 'retinoids']),
        'حساسة من: العطور، الريتينول',
      );
      expect(en.sensitivitySummary(null, const []), en.unspecified);
    });
  });
}
