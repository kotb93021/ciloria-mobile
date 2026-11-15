// PROMPT 54 Steps 2 + 3 — owned-products builder.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/routine_provider.dart';
import 'package:nadara_mobile/ui/screens/owned_products_routine_screen.dart';
import 'package:provider/provider.dart';

import 'prompt54_builder_harness.dart';

final _latin = RegExp(r'[A-Za-z]');

Future<void> _build(WidgetTester tester) async {
  final button = find.byKey(const Key('owned_products_build'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

Future<void> _select(WidgetTester tester, int scanId) async {
  final tile = find.byKey(Key('owned_product_$scanId'));
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pump();
}

RoutineProvider _routines(WidgetTester tester) =>
    Provider.of<RoutineProvider>(
      tester.element(find.byType(Navigator).first),
      listen: false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = AppLocalizations(const Locale('en'));

  testWidgets('0 products: generate disabled with a gentle hint',
      (tester) async {
    final fake = await pumpBuilder(tester);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('owned_products_build')),
    );
    expect(button.onPressed, isNull);
    expect(find.byKey(const Key('owned_products_select_hint')), findsOneWidget);
    expect(find.text(en.ownedProductsSelectAtLeastOne), findsOneWidget);
    expect(fake.generateCalls, isEmpty);
  });

  testWidgets('1 product: free build, no blocking dialog, 1 step each',
      (tester) async {
    final fake = await pumpBuilder(tester, history: passedRows(1));
    await _select(tester, 100);
    expect(find.byKey(const Key('owned_products_select_hint')), findsNothing);
    await _build(tester);

    expect(fake.generateCalls, hasLength(1));
    expect(fake.generateCalls.single['products'], ['Product 1']);
    expect(fake.generateCalls.single['product_ids'], [100]);
    expect(find.text(en.ownedProductsMissingTitle), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(en.ownedProductsWhatsMissingChip), findsOneWidget);
    expect(find.byKey(const Key('owned_products_open_home')), findsOneWidget);

    final routine = _routines(tester).routine!;
    expect(routine.morningStepsBrief, hasLength(1));
    expect(routine.nightStepsBrief, hasLength(1));
  });

  testWidgets('8 products across 8 categories: all selectable, 8 steps',
      (tester) async {
    final fake = await pumpBuilder(tester, history: passedRows(8));
    for (final cat in kEightCategories) {
      expect(find.byKey(Key('owned_cat_title_$cat')), findsOneWidget,
          reason: cat);
    }
    for (var i = 0; i < 8; i++) {
      await _select(tester, 100 + i);
    }
    await _build(tester);
    expect(fake.generateCalls.single['products'], hasLength(8));
    expect(fake.generateCalls.single['product_ids'], hasLength(8));
    final routine = _routines(tester).routine!;
    expect(routine.morningStepsBrief, hasLength(8));
    expect(routine.nightStepsBrief, hasLength(8));
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('3 selected of 8: generate sends only those 3', (tester) async {
    final fake = await pumpBuilder(tester, history: passedRows(8));
    for (final id in [100, 103, 105]) {
      await _select(tester, id);
    }
    await _build(tester);
    expect(fake.generateCalls.single['product_ids'], [100, 103, 105]);
    expect(_routines(tester).routine!.morningStepsBrief, hasLength(3));
  });

  testWidgets(
    'every scanned product is listed (red too); no-verdict is muted and not selectable; no excluded line',
    (tester) async {
      await pumpBuilder(
        tester,
        history: [
          histRow(id: 1, label: 'Passed', category: 'cleansers_removers'),
          histRow(
            id: 2,
            label: 'Flagged',
            category: 'serums_treatments',
            flagged: true,
          ),
          histRow(
            id: 3,
            label: 'Mismatch',
            category: 'moisturizers_barrier',
            skinOk: false,
          ),
          histRow(id: 4, label: 'Low', category: 'sun_care', score: 4),
          histRow(
            id: 5,
            label: 'Identity only',
            category: 'toners_mists',
            score: 0,
            skinOk: false,
            ingredients: 'Brand Identity only INGREDIENTS:',
          ),
        ],
      );
      // PROMPT 55B: all five are listed; only the no-verdict one is not pickable.
      for (final id in [1, 2, 3, 4, 5]) {
        expect(
          find.byKey(Key('owned_product_$id')),
          findsOneWidget,
          reason: 'id $id',
        );
      }
      for (final id in [1, 2, 3, 4]) {
        expect(
          tester
              .widget<FilterChip>(find.byKey(Key('owned_product_$id')))
              .onSelected,
          isNotNull,
          reason: 'id $id is selectable',
        );
      }
      expect(
        tester
            .widget<FilterChip>(find.byKey(const Key('owned_product_5')))
            .onSelected,
        isNull,
      );
      expect(
        find.byKey(const Key('owned_products_not_included')),
        findsNothing,
      );
    },
  );
  testWidgets('irritated-now and clinic buttons are on the builder', (
    tester,
  ) async {
    await pumpBuilder(tester, history: passedRows(1));
    final irritated = find.byKey(const Key('owned_products_irritated_now'));
    final clinic = find.byKey(const Key('owned_products_find_clinic'));
    expect(irritated, findsOneWidget);
    expect(clinic, findsOneWidget);
    await tester.ensureVisible(irritated);
    await tester.tap(irritated);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('Arabic mode: category titles and look-for hints have no English',
      (tester) async {
    await pumpBuilder(tester, locale: 'ar', history: passedRows(8));
    for (final cat in kEightCategories) {
      for (final key in ['owned_cat_title_$cat', 'owned_cat_lookfor_$cat']) {
        final f = find.byKey(Key(key));
        if (f.evaluate().isEmpty) continue;
        final texts = find.descendant(of: f, matching: find.byType(Text));
        final scope = texts.evaluate().isEmpty ? f : texts;
        for (final t in tester.widgetList<Text>(scope)) {
          expect(_latin.hasMatch(t.data ?? ''), isFalse,
              reason: '$key: ${t.data}');
        }
      }
    }
    expect(find.textContaining('A light toner or mist'), findsNothing);
    final hint = find.byKey(const Key('owned_products_select_hint'));
    expect(_latin.hasMatch(tester.widget<Text>(hint).data ?? ''), isFalse);
  });

  testWidgets('goals are sent with the build', (tester) async {
    final fake = await pumpBuilder(tester, history: passedRows(1));
    await tester.tap(find.byKey(const Key('owned_goal_hydration')));
    await tester.pump();
    await _select(tester, 100);
    await _build(tester);
    expect(fake.generateCalls.single['goals'], ['hydration']);
  });

  test('builder screen type is exported', () {
    expect(OwnedProductsRoutineScreen, isNotNull);
  });
}
