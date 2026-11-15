// PROMPT 55B — routine builder pick-any chips: every scanned product listed,
// red selectable, no-verdict muted, no «Add» button, request carries ids.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/routine_provider.dart';
import 'package:nadara_mobile/ui/screens/scan_screen.dart';
import 'package:nadara_mobile/utils/routine_builder_candidates.dart';
import 'package:provider/provider.dart';

import 'prompt54_builder_harness.dart';

List<Map<String, dynamic>> _mixedHistory() => [
  histRow(
    id: 1,
    label: 'Green Cleanser',
    category: 'cleansers_removers',
    score: 7,
  ),
  histRow(
    id: 2,
    label: 'Red Serum',
    category: 'serums_treatments',
    flagged: true,
    score: 5,
  ),
  histRow(
    id: 3,
    label: 'Blank Toner',
    category: 'toners_mists',
    score: 0,
    skinOk: false,
    ingredients: 'Brand Blank Toner INGREDIENTS:',
  ),
];

FilterChip _chip(WidgetTester tester, int id) =>
    tester.widget<FilterChip>(find.byKey(Key('owned_product_$id')));

Future<void> _tap(WidgetTester tester, int id) async {
  final f = find.byKey(Key('owned_product_$id'));
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pump();
}

RoutineProvider _routines(WidgetTester tester) => Provider.of<RoutineProvider>(
  tester.element(find.byType(Navigator).first),
  listen: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = AppLocalizations(const Locale('en'));
  final ar = AppLocalizations(const Locale('ar'));

  group('copy', () {
    test('intro is exact (AR feminine + EN)', () {
      expect(
        ar.ownedProductsIntro,
        'روتينك بيتبني من المنتجات اللي اخترتيها، ونتايج فحص وشك (لو عملتيه)، ونوع بشرتك. اختاري المنتجات اللي عايزاها في روتينك.',
      );
      expect(
        en.ownedProductsIntro,
        'Your routine is built from the products you pick, your face scan results (if you did one) and your skin type. Tap the products you want in your routine.',
      );
    });

    test('markers + no-score CTA are exact', () {
      expect(ar.ownedProductsPassedMarker, 'عدّى الفحص');
      expect(ar.ownedProductsConcernMarker, 'فيه مادة مقلقة');
      expect(ar.ownedProductsNoScoreCta, 'مفيش درجة — صوّري المكونات');
      expect(ar.ownedProductsCheckScore(7), 'درجة الفحص: 7/10');
      expect(en.ownedProductsCheckScore(7), 'Check score: 7/10');
    });

    test('no «آمن» / safe in the new strings', () {
      for (final s in [
        ar.ownedProductsIntro,
        ar.ownedProductsPassedMarker,
        ar.ownedProductsConcernMarker,
        ar.ownedProductsNoScoreCta,
      ]) {
        expect(s.contains('آمن'), isFalse, reason: s);
      }
      for (final s in [
        en.ownedProductsIntro,
        en.ownedProductsPassedMarker,
        en.ownedProductsConcernMarker,
        en.ownedProductsNoScoreCta,
      ]) {
        expect(s.toLowerCase().contains('safe'), isFalse, reason: s);
      }
    });
  });

  group('chips', () {
    testWidgets('all scanned products listed; no Add button / subtitle', (
      tester,
    ) async {
      await pumpBuilder(tester, history: _mixedHistory());
      for (final id in [1, 2, 3]) {
        expect(find.byKey(Key('owned_product_$id')), findsOneWidget);
      }
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text('Add'), findsNothing);
      expect(
        find.byKey(const Key('owned_products_not_included')),
        findsNothing,
      );
      expect(find.byKey(const Key('owned_products_intro')), findsOneWidget);
      expect(find.text(en.ownedProductsIntro), findsOneWidget);
    });

    testWidgets('shows name, check score and the passed / concern marker', (
      tester,
    ) async {
      await pumpBuilder(tester, history: _mixedHistory());
      expect(find.text('Green Cleanser'), findsOneWidget);
      expect(find.text(en.ownedProductsCheckScore(7)), findsOneWidget);
      expect(find.text(en.ownedProductsCheckScore(5)), findsOneWidget);
      expect(
        find.byKey(const Key('owned_product_marker_passed_1')),
        findsOneWidget,
      );
      expect(find.text(en.ownedProductsPassedMarker), findsOneWidget);
      expect(
        find.byKey(const Key('owned_product_marker_concern_2')),
        findsOneWidget,
      );
      expect(find.text(en.ownedProductsConcernMarker), findsOneWidget);
      // No-verdict row: no score, no marker.
      expect(find.byKey(const Key('owned_product_score_3')), findsNothing);
      expect(
        find.byKey(const Key('owned_product_marker_passed_3')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('owned_product_marker_concern_3')),
        findsNothing,
      );
    });

    testWidgets('Arabic markers render', (tester) async {
      await pumpBuilder(tester, locale: 'ar', history: _mixedHistory());
      expect(find.text(ar.ownedProductsPassedMarker), findsOneWidget);
      expect(find.text(ar.ownedProductsConcernMarker), findsOneWidget);
      expect(find.text(ar.ownedProductsCheckScore(7)), findsOneWidget);
      expect(find.text(ar.ownedProductsNoScoreCta), findsOneWidget);
    });

    testWidgets('tap toggles with a check, like the goal chips', (
      tester,
    ) async {
      await pumpBuilder(tester, history: _mixedHistory());
      expect(_chip(tester, 1).selected, isFalse);
      await _tap(tester, 1);
      expect(_chip(tester, 1).selected, isTrue);
      await _tap(tester, 1);
      expect(_chip(tester, 1).selected, isFalse);
    });

    testWidgets('red products ARE selectable and are sent as product_ids', (
      tester,
    ) async {
      final fake = await pumpBuilder(tester, history: _mixedHistory());
      expect(_chip(tester, 2).onSelected, isNotNull);
      await _tap(tester, 1);
      await _tap(tester, 2);
      expect(_chip(tester, 2).selected, isTrue);

      final button = find.byKey(const Key('owned_products_build'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(fake.generateCalls, hasLength(1));
      expect(fake.generateCalls.single['product_ids'], [1, 2]);
      expect(fake.generateCalls.single['products'], [
        'Green Cleanser',
        'Red Serum',
      ]);
      expect(_routines(tester).routine!.morningStepsBrief, hasLength(2));
    });

    testWidgets('no-verdict product is muted and cannot be selected', (
      tester,
    ) async {
      final fake = await pumpBuilder(tester, history: _mixedHistory());
      expect(_chip(tester, 3).onSelected, isNull);
      expect(_chip(tester, 3).selected, isFalse);
      final opacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.byKey(const Key('owned_product_3')),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, lessThan(1));

      await tester.ensureVisible(find.byKey(const Key('owned_product_3')));
      await tester.tap(find.byKey(const Key('owned_product_3')));
      await tester.pump();
      expect(_chip(tester, 3).selected, isFalse);
      // Nothing selected => still cannot build.
      final build = tester.widget<FilledButton>(
        find.byKey(const Key('owned_products_build')),
      );
      expect(build.onPressed, isNull);
      expect(fake.generateCalls, isEmpty);
    });

    testWidgets('no-verdict CTA «No score — photograph…» opens the camera', (
      tester,
    ) async {
      await pumpBuilder(tester, history: _mixedHistory());
      expect(find.text(en.ownedProductsNoScoreCta), findsOneWidget);
      final cta = find.byKey(const Key('owned_product_scan_3'));
      await tester.ensureVisible(cta);
      await tester.tap(cta);
      await tester.pumpAndSettle();
      expect(find.byType(ScanScreen), findsOneWidget);
    });

    testWidgets('passed products have no scan CTA', (tester) async {
      await pumpBuilder(tester, history: _mixedHistory());
      expect(find.byKey(const Key('owned_product_scan_1')), findsNothing);
      expect(find.byKey(const Key('owned_product_scan_2')), findsNothing);
    });
  });

  group('candidates parsing', () {
    test('server fields: score, passed, has_verdict, selectable', () {
      final snap = parseRoutineCandidatesResponse({
        'categories': {
          'cleansers_removers': [
            {
              'scan_id': 1,
              'display_name': 'Green',
              'safety_score': 8,
              'passed': true,
              'has_verdict': true,
              'selectable': true,
            },
          ],
          'serums_treatments': [
            {
              'scan_id': 2,
              'display_name': 'Red',
              'safety_score': 5,
              'passed': false,
              'has_verdict': true,
              'selectable': true,
            },
          ],
          'toners_mists': [
            {
              'scan_id': 3,
              'display_name': 'Blank',
              'safety_score': 0,
              'passed': false,
              'has_verdict': false,
              'selectable': false,
            },
          ],
        },
        'unknown_category': [],
      }, languageCode: 'en');
      final green = snap.byCategory['cleansers_removers']!.single;
      final red = snap.byCategory['serums_treatments']!.single;
      final blank = snap.byCategory['toners_mists']!.single;
      expect(green.safetyScore, 8);
      expect(green.passed, isTrue);
      expect(green.selectable, isTrue);
      expect(red.passed, isFalse);
      expect(red.selectable, isTrue, reason: 'red products are selectable');
      expect(blank.hasVerdict, isFalse);
      expect(blank.selectable, isFalse);
    });

    test('older server rows (no new fields) are enriched from history', () {
      final snap = parseRoutineCandidatesResponse({
        'categories': {
          'serums_treatments': [
            {'scan_id': 2, 'display_name': 'Red'},
          ],
        },
      }, languageCode: 'en');
      final enriched = withHistoryFacts(snap, [
        ScanHistoryItem.fromJson(
          histRow(
            id: 2,
            label: 'Red',
            category: 'serums_treatments',
            flagged: true,
            score: 6,
          ),
        ),
      ]);
      final row = enriched.byCategory['serums_treatments']!.single;
      expect(row.safetyScore, 6);
      expect(row.passed, isFalse);
      expect(row.selectable, isTrue);
    });

    test('nothing is dropped by withHistoryFacts (red + no-verdict stay)', () {
      final history = [
        for (final r in _mixedHistory()) ScanHistoryItem.fromJson(r),
      ];
      expect(history.where((h) => !h.isSafe), hasLength(2));
      final snap = withHistoryFacts(
        parseRoutineCandidatesResponse({
          'categories': {
            'cleansers_removers': [
              {'scan_id': 1, 'display_name': 'Green'},
            ],
            'serums_treatments': [
              {'scan_id': 2, 'display_name': 'Red'},
            ],
            'toners_mists': [
              {'scan_id': 3, 'display_name': 'Blank'},
            ],
          },
        }, languageCode: 'en'),
        history,
      );
      final all = snap.byCategory.values.expand((e) => e).toList();
      expect(all.map((p) => p.scanId), containsAll([1, 2, 3]));
      expect(all.firstWhere((p) => p.scanId == 3).selectable, isFalse);
    });
  });
}
