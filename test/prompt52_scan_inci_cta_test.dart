// PROMPT 52 Step 4 — «صوّري قائمة المكونات لنتيجة أدق» is a tappable primary
// button on identity_only / partial / unverified results, never on a full verdict.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
import 'package:nadara_mobile/ui/screens/scan_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ctaKey = Key('scan_ingredient_list_cta');
const _tipKey = Key('scan_ingredient_list_tip');

ScanAnalysisResult _result({
  String analysisSource = 'ingredients_from_photo',
  bool partial = false,
  String verification = 'verified',
  String ingredientsSource = 'label',
}) {
  return ScanAnalysisResult(
    scanId: 7,
    compatibilityScore: 0.7,
    safetyScore: 7,
    skinTypeCompatibility: true,
    harmfulIngredients: const [],
    medicalVerdict: '',
    recommendedAlternatives: const [],
    fromCache: false,
    analysisSource: analysisSource,
    ingredientsPartial: partial,
    verification: verification,
    ingredientsSource: ingredientsSource,
  );
}

Widget _host({
  required Locale locale,
  required Widget Function(BuildContext) builder,
  ScanProvider? scan,
}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(360, 1600)),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider<ScanProvider>.value(
          value: scan ?? ScanProvider(),
        ),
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
        home: Scaffold(body: Builder(builder: builder)),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final tiers = <String, ScanAnalysisResult>{
    'identity_only': _result(analysisSource: 'identity_only'),
    'partial': _result(partial: true),
    'unverified': _result(
      analysisSource: 'name_lookup',
      verification: 'unverified',
      ingredientsSource: 'web_search',
    ),
  };

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final entry in tiers.entries) {
      testWidgets(
          'INCI CTA is a tappable primary button on ${entry.key} '
          '(${locale.languageCode})', (tester) async {
        final l10n = AppLocalizations(locale);
        var taps = 0;
        await tester.pumpWidget(
          _host(
            locale: locale,
            builder: (_) => ScanReportBody(
              result: entry.value,
              onScanIngredientList: () => taps++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cta = find.byKey(_ctaKey);
        expect(cta, findsOneWidget);
        expect(tester.widget(cta), isA<FilledButton>());
        expect(
          find.descendant(
            of: cta,
            matching: find.text(l10n.scanNameLookupExactCta),
          ),
          findsOneWidget,
        );
        expect(find.byKey(_tipKey), findsOneWidget);
        expect(find.text(l10n.scanIngredientListTip), findsOneWidget);

        await tester.ensureVisible(cta);
        await tester.tap(cta);
        await tester.pump();
        expect(taps, 1);
      });
    }
  }

  testWidgets('INCI CTA is NOT shown on a full verdict', (tester) async {
    for (final full in [
      _result(),
      _result(analysisSource: 'name_lookup', ingredientsSource: 'obf'),
    ]) {
      await tester.pumpWidget(
        _host(
          locale: const Locale('en'),
          builder: (_) => ScanReportBody(
            result: full,
            onScanIngredientList: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(full.hidesScore, isFalse);
      expect(find.byKey(_ctaKey), findsNothing);
      expect(find.byKey(_tipKey), findsNothing);
    }
  });

  testWidgets(
      'tapping the CTA starts a new scan (back to camera/gallery chooser) '
      'and shows the INCI tip', (tester) async {
    final l10n = AppLocalizations(const Locale('ar'));
    final scan = ScanProvider();
    scan.debugSetPickedImageForTest(File('dummy.jpg'));
    expect(scan.pickedImage, isNotNull);

    await tester.pumpWidget(
      _host(
        locale: const Locale('ar'),
        scan: scan,
        builder: (context) => ScanReportBody(
          result: tiers['identity_only']!,
          onScanIngredientList: () => startIngredientListScan(context),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(_ctaKey));
    await tester.tap(find.byKey(_ctaKey));
    await tester.pump();

    expect(scan.pickedImage, isNull);
    expect(scan.analysisResult, isNull);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(l10n.scanIngredientListTip),
      ),
      findsOneWidget,
    );
  });

  test('tip copy: ar feminine imperative + en, mentions INCI', () {
    final ar = AppLocalizations(const Locale('ar')).scanIngredientListTip;
    final en = AppLocalizations(const Locale('en')).scanIngredientListTip;
    expect(ar, contains('صوّري'));
    expect(ar, contains('INCI'));
    expect(en, contains('INCI'));
    expect(en.toLowerCase(), contains('back of the pack'));
  });
}
