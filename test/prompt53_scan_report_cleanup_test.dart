// PROMPT 53 — scan report cleanup, unknown-product message flow, data sources.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/chat_entry_button.dart';
import 'package:nadara_mobile/ui/widgets/data_sources_sheet.dart';
import 'package:nadara_mobile/ui/widgets/personal_note_card.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _obfLine = 'Product data: Open Beauty Facts (ODbL)';
const _serverDisclaimer = 'ده توجيه تعليمي عام مش تشخيص طبي ولا ترشيح لمنتج معيّن.';
const _oldGuidanceIntroAr =
    'توجيه تعليمي عام — مش ترشيح لمنتج أو براند. افحصي المكوّنات قبل الشراء.';
const _oldGuidanceIntroEn =
    'General educational guidance — not a product or brand pick. Scan ingredients before you buy.';
const _oldExactCtaAr = 'صوّري قائمة المكونات لنتيجة أدق';
const _oldFoundTitleAr = 'المكونات اللي اتلاقت';

const _guidance = ScanGuidance(
  lookFor: [GuidanceLookForItem(ingredientType: 'niacinamide', why: 'pores')],
  watchOut: ['strong fragrance'],
  textureTip: 'Light gel texture.',
  disclaimer: _serverDisclaimer,
  why: 'Category why',
  scanNext: 'Scan it next',
);

ScanAnalysisResult _full({
  String analysisSource = 'ingredients_from_photo',
  String ingredientsSource = 'label',
  List<HarmfulIngredient> harmful = const [
    HarmfulIngredient(name: 'Parfum', reason: 'fragrance can irritate'),
  ],
}) {
  return ScanAnalysisResult(
    scanId: 5,
    compatibilityScore: 0.8,
    safetyScore: 8,
    skinTypeCompatibility: true,
    harmfulIngredients: harmful,
    medicalVerdict: '',
    recommendedAlternatives: const [],
    fromCache: false,
    guidance: _guidance,
    detectedBrand: 'Brand',
    detectedProductName: 'Cream',
    analysisSource: analysisSource,
    ingredientsSource: ingredientsSource,
    lookupNotice: '$_obfLine — looked up from the product name.',
    ingredientsSourceLabel: 'Open Beauty Facts',
    foundIngredients: const ['Aqua', 'Glycerin', 'Parfum'],
  );
}

ScanAnalysisResult _noVerdict(String tier) {
  return ScanAnalysisResult(
    scanId: 9,
    compatibilityScore: 0,
    safetyScore: 0,
    skinTypeCompatibility: false,
    harmfulIngredients: const [],
    medicalVerdict: 'server notice',
    recommendedAlternatives: const [],
    fromCache: false,
    guidance: _guidance,
    detectedBrand: 'Brand',
    detectedProductName: 'Serum',
    analysisSource: tier == 'identity_only' ? 'identity_only' : 'name_lookup',
    ingredientsSource: tier == 'identity_only' ? 'none' : 'web_search',
    ingredientsPartial: tier == 'partial',
    verification: tier == 'partial' ? 'verified' : 'unverified',
    lookupNotice: '$_obfLine — notice',
    foundIngredients:
        tier == 'identity_only' ? const [] : const ['Aqua', 'Glycerin'],
  );
}

Widget _host(Widget child, {Locale locale = const Locale('ar')}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(400, 2400)),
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

double _y(WidgetTester tester, Finder f) => tester.getTopLeft(f.first).dy;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final ar = AppLocalizations(const Locale('ar'));
  final en = AppLocalizations(const Locale('en'));

  group('Step 1 — full report (photo_verified / name_lookup_verified)', () {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      final l10n = AppLocalizations(locale);
      testWidgets('photo_verified shows only the 7 sections in order '
          '(${locale.languageCode})', (tester) async {
        await tester.pumpWidget(_host(
          ScanReportBody(
            result: _full(),
            footer: const Text('FOOTER'),
          ),
          locale: locale,
        ));
        await tester.pumpAndSettle();

        final order = [
          find.byKey(const Key('scan_report_title')),
          find.byKey(const Key('scan_verdict_card')),
          find.byKey(const Key('scan_ciloria_verdict_card')),
          find.byKey(const Key('scan_avoid_card')),
          find.byKey(const Key('scan_personal_note_card')),
          find.byKey(const Key('scan_natural_tip_card')),
          find.byType(ChatEntryButton),
          find.text('FOOTER'),
        ];
        for (final f in order) {
          expect(f, findsOneWidget);
        }
        for (var i = 1; i < order.length; i++) {
          expect(_y(tester, order[i]), greaterThan(_y(tester, order[i - 1])),
              reason: 'section $i out of order');
        }
        expect(find.text('Brand · Cream'), findsOneWidget);
        expect(find.text(l10n.scanVerdictUnsafe), findsOneWidget);
        expect(find.text(l10n.scanSafetyScore(8)), findsOneWidget);
        expect(find.text(l10n.scanCiloriaVerdictTitle), findsOneWidget);

        // Removed paths.
        expect(find.textContaining('Open Beauty Facts'), findsNothing);
        expect(find.textContaining('ODbL'), findsNothing);
        expect(find.text(_oldExactCtaAr), findsNothing);
        expect(find.text('Scan the ingredient list for an exact result'),
            findsNothing);
        expect(find.text(_oldFoundTitleAr), findsNothing);
        expect(find.text('Aqua, Glycerin, Parfum'), findsNothing);
        expect(find.text(_oldGuidanceIntroAr), findsNothing);
        expect(find.text(_oldGuidanceIntroEn), findsNothing);
        expect(find.text(_serverDisclaimer), findsNothing);
        expect(
          find.byKey(const Key('scan_name_lookup_data_line')),
          findsNothing,
        );
        // PROMPT 55B: the guidance card is replaced by ONE personal note.
        expect(find.text(l10n.scanPersonalNoteTitle), findsOneWidget);
        expect(find.text('niacinamide'), findsNothing);
        expect(find.text('Light gel texture.'), findsNothing);
        expect(find.textContaining('Found one'), findsNothing);
        expect(find.textContaining('لقيتي واحد'), findsNothing);
      });

      testWidgets('name_lookup_verified adds exactly one data line at the end '
          'of the verdict section (${locale.languageCode})', (tester) async {
        await tester.pumpWidget(_host(
          ScanReportBody(
            result: _full(
              analysisSource: 'name_lookup',
              ingredientsSource: 'open_beauty_facts',
            ),
          ),
          locale: locale,
        ));
        await tester.pumpAndSettle();
        final line = find.byKey(const Key('scan_name_lookup_data_line'));
        expect(line, findsOneWidget);
        expect(find.text(l10n.scanNameLookupDataLine), findsOneWidget);
        expect(_y(tester, line),
            greaterThan(_y(tester, find.byKey(const Key('scan_ciloria_verdict_card')))));
        expect(_y(tester, line),
            lessThan(_y(tester, find.byKey(const Key('scan_avoid_card')))));
        expect(find.textContaining('Open Beauty Facts'), findsNothing);
        expect(find.textContaining('ODbL'), findsNothing);
        expect(find.text(_oldExactCtaAr), findsNothing);
        expect(find.text('Aqua, Glycerin, Parfum'), findsNothing);
      });
    }

    test('name-lookup data line: exact copy, no source or method', () {
      expect(ar.scanNameLookupDataLine, 'النتيجة دي حسب بيانات المنتج المتاحة.');
      expect(en.scanNameLookupDataLine,
          'This result is based on the product data available.');
      for (final s in [ar.scanNameLookupDataLine, en.scanNameLookupDataLine]) {
        for (final banned in [
          'Open Beauty',
          'ODbL',
          'web',
          'Google',
          'اسم المنتج',
          'بحث',
        ]) {
          expect(s.contains(banned), isFalse, reason: banned);
        }
      }
      expect(kScanShowNameLookupDataLine, isTrue);
    });

    test('verdict-details card renamed (no profession)', () {
      expect(ar.scanCiloriaVerdictTitle, 'قرار سيلوريا');
      expect(en.scanCiloriaVerdictTitle, 'Ciloria verdict');
    });

    test(
      'verdict templates use real singular / dual / plural / zero forms',
      () {
        String arFlags(int n) => ar.scanTemplateVerdictFlags(5, n, '');
        String enFlags(int n) => en.scanTemplateVerdictFlags(5, n, '');
        expect(arFlags(0), contains('مرصدناش مكونات مقلقة'));
        expect(arFlags(1), contains('رصدنا مكون واحد مقلق'));
        expect(arFlags(2), contains('رصدنا مكونين مقلقين'));
        expect(arFlags(3), contains('رصدنا 3 مكونات مقلقة'));
        expect(arFlags(11), contains('رصدنا 11 مكون مقلق'));
        expect(enFlags(0), contains('we found no concerning ingredients'));
        expect(enFlags(1), contains('we found 1 concerning ingredient for'));
        expect(enFlags(3), contains('we found 3 concerning ingredients'));

        String arBoth(int n) =>
            ar.scanTemplateVerdictMismatchAndFlags(5, n, '');
        String enBoth(int n) =>
            en.scanTemplateVerdictMismatchAndFlags(5, n, '');
        expect(arBoth(1), contains('وفيه مكون واحد مقلق'));
        expect(arBoth(2), contains('وفيه مكونين مقلقين'));
        expect(arBoth(4), contains('وفيه 4 مكونات مقلقة'));
        expect(enBoth(1), contains('with 1 concerning ingredient'));
        expect(enBoth(2), contains('with 2 concerning ingredients'));

      for (var n = 0; n < 15; n++) {
        for (final s in [arFlags(n), enFlags(n), arBoth(n), enBoth(n)]) {
          expect(s, isNot(contains('(ات)')));
          expect(s, isNot(contains('(s)')));
        }
      }
    });
  });

  group('Step 3 — unknown / uncommon product message screen', () {
    for (final tier in const ['identity_only', 'partial', 'unverified']) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        final l10n = AppLocalizations(locale);
        testWidgets('$tier shows the message screen only '
            '(${locale.languageCode})', (tester) async {
          var taps = 0;
          await tester.pumpWidget(_host(
            ScanReportBody(
              result: _noVerdict(tier),
              personalSuspectHits: const [],
              onScanIngredientList: () => taps++,
              footer: OutlinedButton(
                onPressed: () {},
                child: Text(l10n.scanAnotherProduct),
              ),
            ),
            locale: locale,
          ));
          await tester.pumpAndSettle();

          expect(find.text('Brand · Serum'), findsOneWidget);
          expect(find.byKey(const Key('scan_unknown_product_message')),
              findsOneWidget);
          expect(find.text(l10n.scanUnknownProductMessage), findsOneWidget);
          final cta = find.byKey(const Key('scan_ingredient_list_cta'));
          expect(tester.widget(cta), isA<FilledButton>());
          expect(
            find.descendant(
              of: cta,
              matching: find.text(l10n.scanPhotographIngredientsCta),
            ),
            findsOneWidget,
          );
          expect(find.text(l10n.scanAnotherProduct), findsOneWidget);
          expect(_y(tester, find.text(l10n.scanAnotherProduct)),
              greaterThan(_y(tester, cta)));
          await tester.tap(cta);
          expect(taps, 1);

          // Nothing from the report layout.
          expect(find.byKey(const Key('scan_verdict_card')), findsNothing);
          expect(find.byKey(const Key('scan_ciloria_verdict_card')),
              findsNothing);
          expect(find.byKey(const Key('scan_avoid_card')), findsNothing);
          expect(find.byType(PersonalNoteCard), findsNothing);
          expect(find.byType(ChatEntryButton), findsNothing);
          expect(find.textContaining(l10n.scanSafetyScore(0)), findsNothing);
          expect(find.text('server notice'), findsNothing);
          expect(find.textContaining('Open Beauty Facts'), findsNothing);
          expect(find.textContaining('notice'), findsNothing);
          expect(find.text('Aqua, Glycerin'), findsNothing);
          expect(find.text('مفيش تقييم نهائي دلوقتي'), findsNothing);
          expect(find.text('مكونات محتملة (غير مؤكدة)'), findsNothing);
          expect(find.text(_oldFoundTitleAr), findsNothing);
          expect(find.text(_oldExactCtaAr), findsNothing);
          expect(find.text('No final score yet'), findsNothing);
          expect(find.byKey(const Key('scan_unknown_sensitivity_warning')),
              findsNothing);
        });
      }
    }

    test('message copy is exact (ar feminine + en)', () {
      expect(
        ar.scanUnknownProductMessage,
        'المنتج ده جديد أو غير رائج ومفيش عنه معلومات متاحة. صوّري المكونات اللي على ضهر العبوة عشان نديكي نتيجة دقيقة.',
      );
      expect(
        en.scanUnknownProductMessage,
        "This product is new or not widely known, and we couldn't find information about it. Photograph the ingredient list on the back of the pack so we can give you an accurate result.",
      );
      expect(ar.scanPhotographIngredientsCta, 'صوّري المكونات');
      expect(en.scanPhotographIngredientsCta, 'Photograph the ingredients');
      expect(ar.scanAnotherProduct, 'فحص منتج آخر');
      expect(en.scanAnotherProduct, 'Scan another product');
      expect(ar.scanSensitivityFullResultCta, 'صوّري المكونات لنتيجة كاملة');
    });

    for (final tier in const ['partial', 'unverified']) {
      testWidgets('$tier + sensitivity match shows one warning card, no '
          'reassurance', (tester) async {
        await tester.pumpWidget(_host(
          ScanReportBody(
            result: _noVerdict(tier),
            personalSuspectHits: const ['Parfum', 'Linalool'],
            onScanIngredientList: () {},
          ),
        ));
        await tester.pumpAndSettle();
        final card = find.byKey(const Key('scan_unknown_sensitivity_warning'));
        expect(card, findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.textContaining('Parfum')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.textContaining('Linalool')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.text(ar.scanSensitivityFullResultCta),
          ),
          findsOneWidget,
        );
        expect(find.text(ar.personalSuspectScanHit('Parfum · Linalool')),
            findsNothing);
        expect(find.textContaining('مش حكم نهائي'), findsNothing);
        expect(find.textContaining('مناسب'), findsNothing);
      });
    }

    testWidgets('identity_only never shows the sensitivity card',
        (tester) async {
      await tester.pumpWidget(_host(
        ScanReportBody(
          result: _noVerdict('identity_only'),
          personalSuspectHits: const ['Parfum'],
          onScanIngredientList: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scan_unknown_sensitivity_warning')),
          findsNothing);
    });

    test('history rows of no-verdict tiers reopen as the message screen', () {
      ScanHistoryItem item({
        required int score,
        required String text,
        List<HarmfulIngredient> harmful = const [],
        bool fits = false,
      }) =>
          ScanHistoryItem(
            scanId: 1,
            productLabel: 'Brand Serum',
            ingredientsText: text,
            skinType: 'oily',
            compatibilityScore: 0,
            safetyScore: score,
            skinTypeCompatibility: fits,
            harmfulIngredients: harmful,
            medicalVerdict: 'notice',
            recommendedAlternatives: const [],
            scanDate: DateTime(2026, 11, 1),
          );

      final identity = item(
        score: 0,
        text: 'PRODUCT: Serum\nBRAND: Brand\nINGREDIENTS:',
      ).toAnalysisResult();
      expect(identity.hidesScore, isTrue);
      expect(identity.isIdentityOnly, isTrue);

      final partial = item(score: 0, text: 'Aqua, Glycerin').toAnalysisResult();
      expect(partial.hidesScore, isTrue);
      expect(partial.isIdentityOnly, isFalse);

      final real = item(score: 8, text: 'Aqua, Glycerin', fits: true)
          .toAnalysisResult();
      expect(real.hidesScore, isFalse);
      final realRed = item(
        score: 3,
        text: 'Aqua, Alcohol Denat',
        harmful: const [HarmfulIngredient(name: 'Alcohol', reason: 'drying')],
      ).toAnalysisResult();
      expect(realRed.hidesScore, isFalse);
    });
  });

  group('Step 2 — Data sources', () {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      final l10n = AppLocalizations(locale);
      testWidgets('row opens the sheet with ODbL line + disclaimer '
          '(${locale.languageCode})', (tester) async {
        await tester.pumpWidget(_host(
          const Center(child: DataSourcesRow()),
          locale: locale,
        ));
        await tester.pumpAndSettle();
        final row = find.byKey(const Key('profile_data_sources_row'));
        expect(row, findsOneWidget);
        expect(find.text(l10n.profileDataSources), findsOneWidget);
        await tester.tap(row);
        await tester.pumpAndSettle();
        final sheet = find.byKey(const Key('data_sources_sheet'));
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.dataSourcesProductData),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(l10n.irritationGuidanceNotDiagnosis),
          ),
          findsOneWidget,
        );
      });
    }

    test('data sources copy', () {
      expect(ar.profileDataSources, 'مصادر البيانات');
      expect(en.profileDataSources, 'Data sources');
      expect(en.dataSourcesProductData, 'Product data: Open Beauty Facts (ODbL)');
      expect(ar.dataSourcesProductData, contains('Open Beauty Facts (ODbL)'));
      expect(ar.irritationGuidanceNotDiagnosis,
          'ده مش تشخيص طبي، ومش بديل لزيارة دكتورة جلدية.');
      expect(en.irritationGuidanceNotDiagnosis,
          'This is not a medical diagnosis and not a substitute for seeing a dermatologist.');
    });
  });
}
