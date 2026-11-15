// PROMPT 55B — one personal-note card replaces the guidance card on the scan
// report: exact fallbacks, mode guards, parsing, rendering, no «Found one?».
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/personal_note_card.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';
import 'package:nadara_mobile/utils/personal_note.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _passedAr =
    'بشرتك ليها طبيعتها الخاصة، فبنقيس كل منتج عليكي إنتي مش على حد تاني. المنتج ده عدّى الفحص حسب اللي حددتيه. جرّبيه على جزء صغير الأول وراقبي بشرتك كام يوم.';
const _passedEn =
    'Your skin is one of a kind, so we check every product against you, not anyone else. This one passed the check based on what you told us. Try it on a small area first and watch how your skin feels for a few days.';
const _triggerAr =
    'بشرتك ليها طبيعتها الخاصة، وإنتي قلتي لنا إن Parfum بيضايقها. المنتج ده فيه Parfum، فمش متوافق مع بشرتك. دوّري على بديل من غيره.';
const _triggerEn =
    'Your skin is one of a kind, and you told us Parfum bothers it. This product contains Parfum, so it isn\'t a match for your skin. Look for an alternative without it.';
const _otherAr =
    'بشرتك ليها طبيعتها الخاصة، ومش كل منتج بيناسبها. المنتج ده فيه Alcohol Denat، فمش متوافق مع بشرتك حسب فحصنا. دوّري على بديل بتركيبة أبسط.';
const _otherEn =
    'Your skin is one of a kind and not every product suits it. This one contains Alcohol Denat, so it isn\'t a match for your skin based on our check. Look for an alternative with a simpler formula.';

ScanAnalysisResult _result({
  int score = 8,
  bool skinOk = true,
  List<HarmfulIngredient> harmful = const [],
  List<PersonalTriggerMatch> matches = const [],
  String personalNote = '',
  String medicalVerdict = '',
  String naturalTip = '',
  ScanGuidance? guidance,
}) {
  return ScanAnalysisResult(
    scanId: 5,
    compatibilityScore: score / 10,
    safetyScore: score,
    skinTypeCompatibility: skinOk,
    harmfulIngredients: harmful,
    medicalVerdict: medicalVerdict,
    recommendedAlternatives: const [],
    fromCache: false,
    naturalTip: naturalTip,
    guidance: guidance,
    detectedBrand: 'Brand',
    detectedProductName: 'Cream',
    personalTriggerMatches: matches,
    personalNote: personalNote,
  );
}

Widget _host(Widget child, {Locale locale = const Locale('en')}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(400, 2600)),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: MaterialApp(
        locale: locale,
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: Scaffold(body: child),
      ),
    ),
  );
}

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/contract/$name').readAsStringSync())
        as Map<String, dynamic>;

const _guidance = ScanGuidance(
  lookFor: [GuidanceLookForItem(ingredientType: 'niacinamide', why: 'pores')],
  watchOut: ['strong fragrance'],
  textureTip: 'Light gel texture.',
  disclaimer: 'edu',
  why: 'Category why',
  scanNext: 'Scan it next',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final ar = AppLocalizations(const Locale('ar'));
  final en = AppLocalizations(const Locale('en'));

  group('exact fallback templates (match core)', () {
    test('passed', () {
      expect(fallbackPersonalNote(ar, passed: true), _passedAr);
      expect(fallbackPersonalNote(en, passed: true), _passedEn);
    });

    test('red with a personal trigger match', () {
      expect(
        fallbackPersonalNote(
          ar,
          passed: false,
          ingredient: 'Parfum',
          personalTrigger: true,
        ),
        _triggerAr,
      );
      expect(
        fallbackPersonalNote(
          en,
          passed: false,
          ingredient: 'Parfum',
          personalTrigger: true,
        ),
        _triggerEn,
      );
    });

    test('red other', () {
      expect(
        fallbackPersonalNote(ar, passed: false, ingredient: 'Alcohol Denat'),
        _otherAr,
      );
      expect(
        fallbackPersonalNote(en, passed: false, ingredient: 'Alcohol Denat'),
        _otherEn,
      );
    });

    test('red with nothing named still reads as a mismatch', () {
      expect(
        fallbackPersonalNote(ar, passed: false),
        contains('مش متوافق مع بشرتك'),
      );
      expect(
        fallbackPersonalNote(en, passed: false),
        contains("isn't a match for your skin"),
      );
    });

    test('ingredient is cleaned (braces / newlines / length)', () {
      final note = fallbackPersonalNote(
        en,
        passed: false,
        ingredient: '{Bad}\nName ${'x' * 200}',
      );
      expect(note.contains('{'), isFalse);
      expect(note.contains('\n'), isFalse);
      expect(note.length, lessThanOrEqualTo(kPersonalNoteMaxLength));
    });
  });

  group('banned wording / skin labels never appear in any fallback', () {
    final all = <String>[
      for (final l in [ar, en]) ...[
        fallbackPersonalNote(l, passed: true),
        fallbackPersonalNote(l, passed: false),
        fallbackPersonalNote(l, passed: false, ingredient: 'Parfum'),
        fallbackPersonalNote(
          l,
          passed: false,
          ingredient: 'Parfum',
          personalTrigger: true,
        ),
      ],
      ar.scanPersonalNoteTitle,
      en.scanPersonalNoteTitle,
    ];

    test('no «آمن» / safe, no profession claim, no skin-type label', () {
      for (final s in all) {
        expect(hasBannedWording(s), isFalse, reason: s);
        expect(containsSkinTypeLabel(s), isFalse, reason: s);
        expect(s.contains('آمن'), isFalse, reason: s);
        expect(s.toLowerCase().contains('safe'), isFalse, reason: s);
      }
    });

    test('titles are exact', () {
      expect(ar.scanPersonalNoteTitle, 'ملاحظة سيلوريا لبشرتك');
      expect(en.scanPersonalNoteTitle, "Ciloria's note for your skin");
    });

    test('guard really detects banned wording', () {
      expect(hasBannedWording('هذا المنتج آمن'), isTrue);
      expect(hasBannedWording('This is safe for you'), isTrue);
      expect(hasBannedWording('ask your dermatologist'), isTrue);
      expect(hasBannedWording('اسألي الدكتور'), isTrue);
      expect(containsSkinTypeLabel('good for oily skin'), isTrue);
      expect(containsSkinTypeLabel('للبشرة الدهنية'), isTrue); // clitic form
      expect(containsSkinTypeLabel('بشرتك الدهنية'), isTrue);
    });
  });

  group('sensitivity mode rules', () {
    final passedAndOther = [
      fallbackPersonalNote(ar, passed: true),
      fallbackPersonalNote(en, passed: true),
      fallbackPersonalNote(ar, passed: false, ingredient: 'Alcohol Denat'),
      fallbackPersonalNote(en, passed: false, ingredient: 'Alcohol Denat'),
      fallbackPersonalNote(ar, passed: false),
      fallbackPersonalNote(en, passed: false),
    ];

    test('none: never mentions sensitivity / triggers / "bothers"', () {
      for (final s in passedAndOther) {
        expect(validatePersonalNote(s, mode: 'none'), isTrue, reason: s);
      }
      expect(validatePersonalNote('Your sensitive skin needs care.'), isFalse);
      expect(validatePersonalNote('بشرتك حساسة'), isFalse);
      expect(validatePersonalNote(_triggerEn, mode: 'none'), isFalse);
      expect(validatePersonalNote(_triggerAr, mode: 'none'), isFalse);
    });

    test('all: gentle care is fine, "you told us X bothers it" is not', () {
      for (final s in passedAndOther) {
        expect(validatePersonalNote(s, mode: 'all'), isTrue, reason: s);
      }
      expect(
        validatePersonalNote('Gentle care helps any skin.', mode: 'all'),
        isTrue,
      );
      expect(validatePersonalNote(_triggerEn, mode: 'all'), isFalse);
      expect(validatePersonalNote(_triggerAr, mode: 'all'), isFalse);
    });

    test('specific: only HER trigger groups, by plain name', () {
      expect(
        validatePersonalNote(
          _triggerEn,
          mode: 'specific',
          triggers: ['fragrance'],
        ),
        isTrue,
      );
      expect(
        validatePersonalNote(
          _triggerAr,
          mode: 'specific',
          triggers: ['fragrance'],
        ),
        isTrue,
      );
      // Naming a group she did not choose is rejected.
      expect(
        validatePersonalNote(
          'Avoid retinol for now.',
          mode: 'specific',
          triggers: ['fragrance'],
        ),
        isFalse,
      );
      expect(
        validatePersonalNote(
          'Retinol is fine to skip.',
          mode: 'specific',
          triggers: ['retinoids'],
        ),
        isTrue,
      );
      // Never the word "sensitive" even in specific mode.
      expect(
        validatePersonalNote(
          'Your sensitive skin dislikes fragrance.',
          mode: 'specific',
          triggers: ['fragrance'],
        ),
        isFalse,
      );
    });

    test('trigger plain names (AR + EN)', () {
      expect(ar.triggerPlainName('fragrance'), 'العطور');
      expect(en.triggerPlainName('fragrance'), 'fragrance');
      expect(en.triggerPlainName('vitamin_c'), 'vitamin C');
      expect(en.triggerPlainName('retinoids'), 'retinol');
      expect(en.triggerPlainName('acids'), 'exfoliating acids');
      expect(ar.triggerPlainName('essential_oils'), 'الزيوت العطرية');
      expect(ar.triggerPlainName('nope'), '');
    });

    test('over-long notes are rejected', () {
      expect(validatePersonalNote('a' * (kPersonalNoteMaxLength + 1)), isFalse);
    });
  });

  group('personalNoteFor (server note first, else deterministic fallback)', () {
    test('uses the server note when present', () {
      final r = _result(personalNote: 'Server note for you.');
      expect(personalNoteFor(r, en), 'Server note for you.');
    });

    test('server note with a skin label is neutralized', () {
      final r = _result(
        personalNote: 'This is not suitable for oily skin, so skip it.',
      );
      final note = personalNoteFor(r, en);
      expect(note, contains("isn't a match for your skin"));
      expect(containsSkinTypeLabel(note), isFalse);
    });

    test('passed (single pass rule) => passed note', () {
      final r = _result();
      expect(r.isSafe, isTrue);
      expect(personalNoteFor(r, ar), _passedAr);
      expect(personalNoteFor(r, en), _passedEn);
    });

    test('red with a personal trigger match => trigger note', () {
      final r = _result(
        harmful: const [HarmfulIngredient(name: 'Parfum', reason: 'x')],
        matches: const [
          PersonalTriggerMatch(code: 'fragrance', ingredient: 'Parfum'),
        ],
      );
      expect(r.isSafe, isFalse);
      expect(personalNoteFor(r, ar), _triggerAr);
      expect(personalNoteFor(r, en), _triggerEn);
    });

    test('red other => names the first flagged ingredient', () {
      final r = _result(
        harmful: const [HarmfulIngredient(name: 'Alcohol Denat', reason: 'x')],
      );
      expect(personalNoteFor(r, ar), _otherAr);
      expect(personalNoteFor(r, en), _otherEn);
    });

    test('red by low score only => no-ingredient mismatch note', () {
      final r = _result(score: 3);
      expect(r.isSafe, isFalse);
      expect(personalNoteFor(r, en), contains("isn't a match for your skin"));
    });
  });

  group('parsing', () {
    test('ScanAnalysisResult parses personal_note (fixtures, ar + en)', () {
      for (final name in [
        'product_scan_result_normal_ar.json',
        'product_scan_result_normal_en.json',
      ]) {
        final json = _fixture(name);
        final r = ScanAnalysisResult.fromJson(json);
        expect(r.personalNote, json['personal_note'], reason: name);
        expect(r.personalNote, isNotEmpty, reason: name);
      }
    });

    test('ScanHistoryItem parses personal_note and keeps it through copy', () {
      final rows =
          jsonDecode(
                File(
                  'test/fixtures/contract/scan_history_list_en.json',
                ).readAsStringSync(),
              )
              as List;
      final first = rows.first as Map<String, dynamic>;
      final item = ScanHistoryItem.fromJson(first);
      expect(item.personalNote, first['personal_note']);
      expect(item.copyWith(brand: 'x').personalNote, item.personalNote);
      expect(item.toAnalysisResult().personalNote, item.personalNote);
    });

    test('missing personal_note => empty string (older server)', () {
      final r = ScanAnalysisResult.fromJson({
        'scan_id': 1,
        'compatibility_score': 0.8,
        'safety_score': 8,
        'skin_type_compatibility': true,
        'harmful_ingredients': [],
        'medical_verdict': '',
        'recommended_alternatives': [],
        'from_cache': false,
      });
      expect(r.personalNote, '');
    });

    test('old guidance fields are still parsed', () {
      final r = ScanAnalysisResult.fromJson({
        'scan_id': 1,
        'compatibility_score': 0.8,
        'safety_score': 8,
        'skin_type_compatibility': true,
        'harmful_ingredients': [],
        'medical_verdict': '',
        'recommended_alternatives': [],
        'from_cache': false,
        'guidance': {
          'look_for': [
            {'ingredient_type': 'ceramides', 'why': 'barrier'},
          ],
        },
      });
      expect(r.guidance!.lookFor.first.ingredientType, 'ceramides');
    });
  });

  group('report rendering', () {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      final l10n = AppLocalizations(locale);
      testWidgets('card shows the server note (${locale.languageCode})', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            ScanReportBody(
              result: _result(personalNote: 'Note from the server.'),
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('scan_personal_note_card')),
          findsOneWidget,
        );
        expect(find.byType(PersonalNoteCard), findsOneWidget);
        expect(find.text(l10n.scanPersonalNoteTitle), findsOneWidget);
        expect(find.text('Note from the server.'), findsOneWidget);
      });

      testWidgets('card falls back to the template (${locale.languageCode})', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(ScanReportBody(result: _result()), locale: locale),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(locale.languageCode == 'ar' ? _passedAr : _passedEn),
          findsOneWidget,
        );
      });

      testWidgets(
        'no Found-one CTA and no old look-for labels, even with guidance '
        '(${locale.languageCode})',
        (tester) async {
          await tester.pumpWidget(
            _host(
              ScanReportBody(result: _result(guidance: _guidance)),
              locale: locale,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('Found one'), findsNothing);
          expect(find.textContaining('لقيتي واحد'), findsNothing);
          expect(find.text(l10n.scanGuidanceTitle), findsNothing);
          expect(find.text(l10n.scanGuidanceLookForLabel), findsNothing);
          expect(find.text(l10n.scanGuidanceWatchOutLabel), findsNothing);
          expect(find.text(l10n.scanGuidanceTextureLabel), findsNothing);
          expect(find.text('niacinamide'), findsNothing);
          expect(find.text('Scan it next'), findsNothing);
          expect(find.text('Category why'), findsNothing);
          expect(
            find.byKey(const Key('scan_guidance_scan_next')),
            findsNothing,
          );
          expect(find.byType(OutlinedButton), findsNothing);
        },
      );
    }

    testWidgets('report keeps verdict, score, Ciloria verdict, tip, ask-chat', (
      tester,
    ) async {
      await tester.pumpWidget(_host(ScanReportBody(result: _result())));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scan_verdict_card')), findsOneWidget);
      expect(find.text(en.scanSafetyScore(8)), findsOneWidget);
      expect(
        find.byKey(const Key('scan_ciloria_verdict_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('scan_avoid_card')), findsOneWidget);
      expect(find.byKey(const Key('scan_natural_tip_card')), findsOneWidget);
    });

    testWidgets('unknown-product message screen has no personal note', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ScanReportBody(
            result: ScanAnalysisResult(
              scanId: 9,
              compatibilityScore: 0,
              safetyScore: 0,
              skinTypeCompatibility: false,
              harmfulIngredients: const [],
              medicalVerdict: '',
              recommendedAlternatives: const [],
              fromCache: false,
              analysisSource: 'identity_only',
              personalNote: 'should not show',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('scan_unknown_product_message')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('scan_personal_note_card')), findsNothing);
    });
  });
}
