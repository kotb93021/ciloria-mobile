// PROMPT 31B — unscanned products note on owned-products result.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/owned_products_routine_result.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Routine _routine({
  int unscannedCount = 0,
  List<String> unscannedNames = const [],
}) {
  return Routine(
    skinType: 'oily',
    skinConcern: 'owned_products',
    morningSteps: const ['Wash'],
    nightSteps: const ['Cream'],
    expertAdvice: 'gentle',
    categories: const [
      RoutineCategoryGroup(
        key: 'cleanser',
        products: [
          RoutineCategoryProduct(id: 1, name: 'Cleanser X', when: ['am']),
        ],
      ),
    ],
    unscannedCount: unscannedCount,
    unscannedNames: unscannedNames,
  );
}

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MediaQuery(
    data: const MediaQueryData(size: Size(360, 800)),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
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
          body: SingleChildScrollView(child: child),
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

  test('parses unscanned_names; legacy omits field', () {
    final withNames = Routine.fromJson({
      'skin_type': 'oily',
      'skin_concern': 'owned_products',
      'morning_steps': [],
      'night_steps': [],
      'expert_advice': '',
      'unscanned_count': 2,
      'unscanned_names': ['Serum A', 'Mask B'],
    });
    expect(withNames.unscannedCount, 2);
    expect(withNames.unscannedNames, ['Serum A', 'Mask B']);

    final legacy = Routine.fromJson({
      'skin_type': 'oily',
      'skin_concern': 'owned_products',
      'morning_steps': [],
      'night_steps': [],
      'expert_advice': '',
    });
    expect(legacy.unscannedCount, 0);
    expect(legacy.unscannedNames, isEmpty);
  });

  testWidgets('hides note when unscanned is zero', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _routine(),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("haven't been scanned"), findsNothing);
    expect(find.textContaining('Scan a product'), findsNothing);
  });

  testWidgets('shows note and opens scan when unscanned > 0', (tester) async {
    var openedScan = false;
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _routine(
            unscannedCount: 2,
            unscannedNames: const ['Serum A', 'Mask B'],
          ),
          autoShowDialog: false,
          onOpenProductScan: () async {
            openedScan = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining("haven't been scanned yet"),
      findsOneWidget,
    );
    expect(find.textContaining('2'), findsWidgets);
    expect(find.text('Scan a product'), findsOneWidget);

    await tester.tap(find.text('Scan a product'));
    await tester.pumpAndSettle();
    expect(openedScan, isTrue);
  });

  testWidgets('shows note from count alone when names omitted', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _routine(unscannedCount: 1),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining("haven't been scanned yet"),
      findsOneWidget,
    );
  });

  testWidgets('arabic unscanned note', (tester) async {
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('ar'),
        OwnedProductsRoutineResultBody(
          routine: _routine(
            unscannedCount: 3,
            unscannedNames: const ['أ', 'ب', 'ج'],
          ),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('لسه متعملش لهم فحص'), findsOneWidget);
    expect(find.text('افحصي منتج'), findsOneWidget);
  });
}
