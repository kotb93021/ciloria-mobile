import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/scan_guidance_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(360, 900)),
    child: ChangeNotifierProvider(
      create: (_) => LanguageProvider(),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('generic guidance has content in ar and en', () {
    final ar = ScanGuidance.generic(AppLocalizations(const Locale('ar')));
    final en = ScanGuidance.generic(AppLocalizations(const Locale('en')));
    expect(ar.hasContent, isTrue);
    expect(en.hasContent, isTrue);
    expect(en.lookFor.first.ingredientType, isNotEmpty);
  });

  testWidgets('missing guidance still renders card via generic fallback',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final guidance = ScanGuidance.generic(en);
    await tester.pumpWidget(
      _wrap(ScanGuidanceCard(guidance: guidance, onFoundOneScan: () {})),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScanGuidanceCard), findsOneWidget);
    expect(find.text(en.scanGuidanceTitle), findsOneWidget);
    // PROMPT 46 C3 — generic uses scanNext when present.
    expect(find.text(en.scanGuidanceScanNext), findsOneWidget);
    expect(find.text(en.scanGuidanceGenericLookFor), findsOneWidget);
  });

  testWidgets('flagged guidance shows look-for and watch-out', (tester) async {
    final guidance = const ScanGuidance(
      lookFor: [
        GuidanceLookForItem(ingredientType: 'niacinamide', why: 'pores'),
      ],
      watchOut: ['fragrance / parfum'],
      textureTip: 'gel',
      disclaimer: 'edu',
    );
    await tester.pumpWidget(
      _wrap(ScanGuidanceCard(guidance: guidance, onFoundOneScan: () {})),
    );
    await tester.pumpAndSettle();
    expect(find.text('niacinamide'), findsOneWidget);
    expect(find.textContaining('fragrance'), findsOneWidget);
  });

  test('fromJson with empty guidance object yields null hasContent path', () {
    final parsed = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.5,
      'safety_score': 5,
      'skin_type_compatibility': true,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'ok',
      'recommended_alternatives': <dynamic>[],
      'guidance': <String, dynamic>{},
      'from_cache': false,
    });
    expect(parsed.guidance, isNull);
    final filled = parsed.withGuidance(
      ScanGuidance.generic(AppLocalizations(const Locale('en'))),
    );
    expect(filled.guidance!.hasContent, isTrue);
  });
}
