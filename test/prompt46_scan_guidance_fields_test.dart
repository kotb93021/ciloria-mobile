// PROMPT 46 C3 — ScanGuidance why / scan_next + generic fallback in UI.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/owned_products_missing_dialog.dart';
import 'package:nadara_mobile/ui/widgets/scan_guidance_card.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(360, 900)),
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
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

ScanAnalysisResult _result({ScanGuidance? guidance}) {
  return ScanAnalysisResult(
    scanId: 7,
    compatibilityScore: 0.7,
    safetyScore: 7,
    skinTypeCompatibility: true,
    harmfulIngredients: const [],
    medicalVerdict: 'ok',
    recommendedAlternatives: const [],
    fromCache: false,
    guidance: guidance,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('fromJson parses why and scan_next', () {
    final g = ScanGuidance.fromJson({
      'look_for': [
        {'ingredient_type': 'niacinamide', 'why': 'pores'},
      ],
      'watch_out': <String>[],
      'texture_tip': '',
      'disclaimer': 'edu',
      'category': 'serum',
      'why': 'Category why line',
      'scan_next': 'Scan it next',
    });
    expect(g.why, 'Category why line');
    expect(g.scanNext, 'Scan it next');
    expect(g.hasContent, isTrue);
  });

  test('generic includes scanNext from l10n (ar+en)', () {
    final ar = ScanGuidance.generic(AppLocalizations(const Locale('ar')));
    final en = ScanGuidance.generic(AppLocalizations(const Locale('en')));
    expect(ar.scanNext, isNotEmpty);
    expect(en.scanNext, isNotEmpty);
    expect(en.scanNext, AppLocalizations(const Locale('en')).scanGuidanceScanNext);
    expect(ar.scanNext, AppLocalizations(const Locale('ar')).scanGuidanceScanNext);
    expect(ar.hasContent, isTrue);
    expect(en.hasContent, isTrue);
  });

  testWidgets('product result shows generic fallback when guidance absent',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(360, 1200)),
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: SeraTheme.light,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ar'), Locale('en')],
            home: Scaffold(
              body: ScanReportBody(result: _result(guidance: null)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScanGuidanceCard), findsOneWidget);
    expect(find.text(en.scanGuidanceGenericLookFor), findsOneWidget);
    expect(find.text(en.scanGuidanceScanNext), findsOneWidget);
  });

  testWidgets('guidance card renders why + scan_next keys', (tester) async {
    const guidance = ScanGuidance(
      lookFor: [
        GuidanceLookForItem(ingredientType: 'ceramides', why: 'barrier'),
      ],
      why: 'Top-level why',
      scanNext: 'Please scan next',
    );
    await tester.pumpWidget(
      _wrap(ScanGuidanceCard(guidance: guidance, onFoundOneScan: () {})),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan_guidance_why')), findsOneWidget);
    expect(find.text('Top-level why'), findsOneWidget);
    expect(find.byKey(const Key('scan_guidance_scan_next')), findsOneWidget);
    expect(find.text('Please scan next'), findsOneWidget);
  });

  testWidgets('missing popup shows generic fallback when guidance absent',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final routine = Routine(
      skinType: 'oily',
      skinConcern: 'owned_products',
      morningSteps: const [],
      nightSteps: const [],
      expertAdvice: 'none',
      missing: const [
        RoutineMissingCategory(
          key: 'sunscreen',
          reasonShort: 'No SPF among eligible products.',
          uncertain: false,
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: routine,
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show more'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text(en.scanGuidanceLookForLabel), findsOneWidget);
    expect(find.textContaining(en.scanGuidanceGenericLookFor), findsOneWidget);
    expect(find.byKey(const Key('missing_guidance_scan_next')), findsOneWidget);
  });
}
