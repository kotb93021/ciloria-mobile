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

Widget _wrap(
  Widget child, {
  Size size = const Size(320, 900),
  Locale locale = const Locale('en'),
}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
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
      home: ChangeNotifierProvider(
        create: (_) => LanguageProvider(),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

ScanGuidance _sampleGuidance() {
  return const ScanGuidance(
    lookFor: [
      GuidanceLookForItem(
        ingredientType: 'niacinamide',
        why: 'Helps with the look of pores.',
      ),
      GuidanceLookForItem(
        ingredientType: 'glycerin',
        why: 'Light hydration.',
      ),
      GuidanceLookForItem(
        ingredientType: 'gel texture',
        why: 'Less greasy feel.',
      ),
    ],
    watchOut: ['fragrance / parfum', 'drying alcohol'],
    textureTip: 'Try a gel or light lotion.',
    disclaimer: 'Educational guidance only.',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('guidance card shows look/watch + CTA, expandable why',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        ScanGuidanceCard(
          guidance: _sampleGuidance(),
          onFoundOneScan: () => tapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('What to look for'), findsOneWidget);
    expect(find.textContaining('niacinamide'), findsOneWidget);
    expect(find.textContaining('fragrance'), findsOneWidget);
    expect(find.textContaining('Found one? Scan it here'), findsOneWidget);
    // Why text hidden until expanded.
    expect(find.text('Helps with the look of pores.'), findsNothing);
    await tester.tap(find.text('Why?').first);
    await tester.pumpAndSettle();
    expect(find.text('Helps with the look of pores.'), findsOneWidget);

    await tester.tap(find.textContaining('Found one?'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);

    // No brand / store / price copy.
    expect(find.textContaining('CeraVe'), findsNothing);
    expect(find.textContaining('http'), findsNothing);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('missing guidance content renders nothing', (tester) async {
    await tester.pumpWidget(
      _wrap(const ScanGuidanceCard(guidance: ScanGuidance())),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScanGuidanceCard), findsOneWidget);
    expect(find.textContaining('What to look for'), findsNothing);
  });

  testWidgets('RTL Arabic guidance at 320px', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ScanGuidanceCard(
          guidance: const ScanGuidance(
            lookFor: [
              GuidanceLookForItem(
                ingredientType: 'نياسيناميد',
                why: 'بيساعد على مظهر المسام.',
              ),
            ],
            watchOut: ['عطور / بارفان'],
            textureTip: 'جرّبي جل خفيف.',
            disclaimer: 'توجيه تعليمي.',
          ),
        ),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('إيه تدوري عليه'), findsOneWidget);
    expect(find.textContaining('لقيتي واحد؟'), findsOneWidget);
    expect(find.textContaining('نياسيناميد'), findsOneWidget);
  });

  test('ScanGuidance.fromJson null-safe for old backend', () {
    final result = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': '',
      'recommended_alternatives': [
        {
          'category_key': 'best_overall',
          'product_type': 'gel',
          'look_for': ['x'],
          'avoid': [],
          'texture_price_hint': '',
          'reason': 'legacy',
        }
      ],
      'from_cache': false,
    });
    expect(result.guidance, isNull);
    expect(result.recommendedAlternatives, isEmpty);
  });

  test('ScanGuidance.fromJson parses look_for', () {
    final result = ScanAnalysisResult.fromJson({
      'scan_id': 2,
      'compatibility_score': 0.5,
      'safety_score': 5,
      'skin_type_compatibility': false,
      'harmful_ingredients': [],
      'medical_verdict': '',
      'recommended_alternatives': [],
      'from_cache': false,
      'guidance': {
        'look_for': [
          {'ingredient_type': 'ceramides', 'why': 'barrier feel'},
        ],
        'watch_out': ['fragrance'],
        'texture_tip': 'cream',
        'disclaimer': 'edu',
        'category': 'moisturizer',
      },
    });
    expect(result.guidance, isNotNull);
    expect(result.guidance!.lookFor.first.ingredientType, 'ceramides');
    expect(result.guidance!.watchOut, ['fragrance']);
  });
}
