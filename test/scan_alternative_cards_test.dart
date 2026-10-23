import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/scan_alternative_cards.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(320, 900),
  double textScale = 1.0,
  Locale locale = const Locale('en'),
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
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

RecommendedAlternative _sampleAlt({String key = 'best_overall'}) {
  return RecommendedAlternative(
    categoryKey: key,
    productType: 'light gel moisturizer',
    lookFor: const ['niacinamide', 'glycerin', 'non-comedogenic'],
    avoid: const [
      'fragrance / parfum',
      'essential oils',
      'denatured alcohol (Alcohol Denat.)',
    ],
    texturePriceHint: 'gel texture — mid tier',
    reason: 'Fits oily skin without heavy oils.',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('criteria card shows look/avoid and CTA (no brand names)',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        SeraAlternativesSection(
          alternatives: [
            _sampleAlt(),
            _sampleAlt(key: 'best_value'),
            _sampleAlt(key: 'best_budget'),
          ],
          onScanBeforeBuy: () => tapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What to look for instead'), findsOneWidget);
    expect(find.textContaining('reading their ingredients'), findsWidgets);
    expect(find.text('light gel moisturizer'), findsWidgets);
    expect(find.textContaining('niacinamide'), findsWidgets);
    expect(find.textContaining('fragrance / parfum'), findsWidgets);
    expect(find.text('CeraVe'), findsNothing);
    expect(find.text('La Roche-Posay'), findsNothing);

    final cta = find.text('Scan it before you buy');
    expect(cta, findsWidgets);

    final button = find.byType(OutlinedButton).first;
    final size = tester.getSize(button);
    expect(size.height, greaterThanOrEqualTo(48.0));

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);

    expect(
      tester.getSemantics(button).label,
      'Scan it before you buy',
    );
  });

  testWidgets('AR strings + no overflow at 320/360 textScale 1.3',
      (tester) async {
    final overflows = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('overflowed')) {
        overflows.add(msg);
      }
      old?.call(details);
    };
    addTearDown(() => FlutterError.onError = old);

    for (final width in [320.0, 360.0]) {
      await tester.pumpWidget(
        _wrap(
          SeraAlternativesSection(
            alternatives: [
              RecommendedAlternative(
                categoryKey: 'best_overall',
                productType: 'مرطب جل خفيف غير كوميدوجينيك',
                lookFor: const ['نياسيناميد', 'جلسرين', 'خالي من العطور'],
                avoid: const [
                  'عطور / بارفان',
                  'زيوت عطرية أساسية',
                  'كحول دناتشر (Alcohol Denat.)',
                ],
                texturePriceHint: 'قوام جل — فئة سعر متوسطة',
                reason: 'يناسب البشرة الدهنية الحساسة من غير سد المسام.',
              ),
            ],
            onScanBeforeBuy: () {},
          ),
          size: Size(width, 1100),
          textScale: 1.3,
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('افحصيه قبل ما تشتريه'), findsOneWidget);
      expect(find.textContaining('إيه تدوري عليه'), findsOneWidget);
    }
    expect(overflows, isEmpty, reason: overflows.join('\n'));
  });

  test('fromJson ignores legacy brand fields for hasCriteria', () {
    final legacy = RecommendedAlternative.fromJson({
      'category_key': 'best_overall',
      'product_name': 'CeraVe Cream',
      'brand': 'CeraVe',
      'reason': '',
    });
    expect(legacy.hasCriteria, isFalse);

    final criteria = RecommendedAlternative.fromJson({
      'category_key': 'best_value',
      'product_type': 'hydrating lotion',
      'look_for': ['ceramides'],
      'avoid': ['fragrance / parfum'],
      'texture_price_hint': 'light — mid',
      'reason': 'Barrier support.',
      'product_name': '',
      'brand': '',
    });
    expect(criteria.hasCriteria, isTrue);
    expect(criteria.productName, isEmpty);
  });
}
