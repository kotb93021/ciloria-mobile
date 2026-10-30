// PROMPT 31A — missing pop-up wording by reason_code + left-out scan row.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/owned_products_missing_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Routine _routineWithMissing(List<RoutineMissingCategory> missing) {
  return Routine(
    skinType: 'oily',
    skinConcern: 'owned_products',
    morningSteps: const ['Wash'],
    nightSteps: const ['Cream'],
    expertAdvice: 'gentle',
    missing: missing,
  );
}

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('en'),
}) {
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
        home: Scaffold(body: child),
      ),
    ),
  );
}

Future<void> _expandMissing(WidgetTester tester) async {
  await tester.tap(find.text('Show more'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('parses reason_code and left_out_ids; legacy payload ok', () {
    final withCodes = RoutineMissingCategory.fromJson({
      'key': 'sunscreen',
      'reason_short': 'server fallback',
      'reason_code': 'left_out_by_scan',
      'left_out_ids': [42, 7],
    });
    expect(withCodes.reasonCode, 'left_out_by_scan');
    expect(withCodes.leftOutIds, [42, 7]);

    final legacy = RoutineMissingCategory.fromJson({
      'key': 'toner',
      'reason_short': 'No toner among eligible products.',
    });
    expect(legacy.reasonCode, isEmpty);
    expect(legacy.leftOutIds, isEmpty);
    expect(legacy.reasonShort, contains('toner'));
  });

  testWidgets('none_owned renders localized wording en', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _routineWithMissing(const [
            RoutineMissingCategory(
              key: 'cleanser',
              reasonCode: 'none_owned',
              reasonShort: 'server says none',
            ),
          ]),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _expandMissing(tester);

    expect(
      find.textContaining("don't have a Cleanser"),
      findsOneWidget,
    );
    expect(find.text('server says none'), findsNothing);
  });

  testWidgets('left_out_by_scan wording + opens scan report', (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _routineWithMissing(const [
            RoutineMissingCategory(
              key: 'sunscreen',
              reasonCode: 'left_out_by_scan',
              reasonShort: 'server left out',
              leftOutIds: [99],
            ),
          ]),
          onAskCiloria: () {},
          onClose: () {},
          onOpenScanReport: (item) async {
            opened.add(item.scanId);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _expandMissing(tester);

    expect(
      find.textContaining("didn't pass its scan"),
      findsOneWidget,
    );
    expect(find.textContaining('use anyway'), findsNothing);
    expect(find.textContaining('Open scan report #99'), findsOneWidget);

    await tester.tap(find.textContaining('Open scan report #99'));
    await tester.pumpAndSettle();
    expect(opened, [99]);
  });

  testWidgets('maybe_unknown renders localized wording en', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _routineWithMissing(const [
            RoutineMissingCategory(
              key: 'moisturizer',
              reasonCode: 'maybe_unknown',
              reasonShort: 'server uncertain',
              uncertain: true,
            ),
          ]),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _expandMissing(tester);

    expect(
      find.textContaining("couldn't tell what some of your products are"),
      findsOneWidget,
    );
  });

  testWidgets('missing reason_code falls back to reason_short', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _routineWithMissing(const [
            RoutineMissingCategory(
              key: 'toner',
              reasonShort: 'Legacy server reason only.',
            ),
          ]),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _expandMissing(tester);

    expect(find.text('Legacy server reason only.'), findsOneWidget);
  });

  testWidgets('arabic reason_code wording feminine', (tester) async {
    await tester.pumpWidget(
      _wrap(
        locale: const Locale('ar'),
        OwnedProductsRoutineDialog(
          routine: _routineWithMissing(const [
            RoutineMissingCategory(
              key: 'sunscreen',
              reasonCode: 'none_owned',
            ),
            RoutineMissingCategory(
              key: 'cleanser',
              reasonCode: 'left_out_by_scan',
              leftOutIds: [5],
            ),
            RoutineMissingCategory(
              key: 'moisturizer',
              reasonCode: 'maybe_unknown',
              uncertain: true,
            ),
          ]),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('عرض المزيد'));
    await tester.pumpAndSettle();

    expect(find.textContaining('واقي شمس'), findsWidgets);
    expect(find.textContaining('عدّاش'), findsOneWidget);
    expect(find.textContaining('نقدرش نحدد'), findsOneWidget);
    expect(find.textContaining('فتح تقرير الفحص #5'), findsOneWidget);
  });

  test('l10n helpers cover all three codes ar+en', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    for (final code in ['none_owned', 'left_out_by_scan', 'maybe_unknown']) {
      final enText = en.ownedProductsMissingReason(code, 'Sunscreen');
      final arText = ar.ownedProductsMissingReason(code, 'واقي شمس');
      expect(enText, isNotEmpty, reason: code);
      expect(arText, isNotEmpty, reason: code);
      expect(RegExp(r'[\u0600-\u06FF]').hasMatch(enText), isFalse);
    }
  });
}

/// Resolve AppLocalizations without a BuildContext (mirrors delegate).
AppLocalizations lookupAppLocalizations(Locale locale) {
  return AppLocalizations(locale);
}
