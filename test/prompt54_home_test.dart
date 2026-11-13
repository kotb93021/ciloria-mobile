// PROMPT 54 Steps 1, 3, 4, 5, 6 — REAL HomeScreen.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/models/treatment_course.dart';
import 'package:nadara_mobile/ui/screens/owned_products_routine_screen.dart';
import 'package:nadara_mobile/ui/widgets/routine_safety_status_chip.dart';
import 'package:nadara_mobile/ui/widgets/treatment_progress_card.dart';

import 'prompt54_builder_harness.dart';
import 'prompt54_home_harness.dart';

final _latin = RegExp(r'[A-Za-z]');

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

ScanHistoryItem _passed(int id, String category) =>
    ScanHistoryItem.fromJson(histRow(id: id, label: 'P$id', category: category));

TreatmentCourse _activeTreatment() {
  final now = DateTime.now();
  return TreatmentCourse(
    userId: '42',
    startAt: now.subtract(const Duration(days: 3)),
    endAt: now.add(const Duration(days: 12)),
    courseTitle: 'Skin course',
    focus: 'Restoring natural hydration and brightening dullness',
    products: const [],
    checkIns: const [],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = AppLocalizations(const Locale('en'));
  final ar = AppLocalizations(const Locale('ar'));

  group('Home entry to the builder', () {
    testWidgets('shown with no face scan and no products', (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      expect(find.byKey(const Key('home_owned_products_cta')), findsOneWidget);
      expect(find.text(en.homeOwnedProductsButton), findsOneWidget);
    });

    testWidgets('shown with a face-scan course and passed products',
        (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        careCourse: homeCareCourse(focusCategories: ['serums_treatments']),
        history: [_passed(1, 'cleansers_removers')],
      );
      expect(find.byKey(const Key('home_owned_products_cta')), findsOneWidget);
    });

    testWidgets('shown even before any routine exists', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const Key('home_owned_products_cta')), findsOneWidget);
    });

    testWidgets('opens the builder', (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      await tester.tap(find.byKey(const Key('home_owned_products_cta')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(OwnedProductsRoutineScreen), findsOneWidget);
    });

    testWidgets('Arabic label is the required wording', (tester) async {
      await pumpHome(tester, locale: 'ar', profileRoutine: homeRoutine());
      expect(find.text('ولّدي روتين من منتجاتي الحالية'), findsOneWidget);
    });
  });

  group('Removed from Home', () {
    testWidgets('skin progress course card is gone (UI only)', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        treatmentCourse: _activeTreatment(),
      );
      expect(find.byType(TreatmentProgressCard), findsNothing);
      expect(
        find.textContaining('Restoring natural hydration'),
        findsNothing,
      );
    });

    testWidgets('camera banner / routine safety chip is gone', (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      expect(find.byType(RoutineSafetyStatusChip), findsNothing);
      expect(find.text(en.routineSafetyChipGrey), findsNothing);
    });

    testWidgets('Arabic camera banner text is gone', (tester) async {
      await pumpHome(tester, locale: 'ar', profileRoutine: homeRoutine());
      expect(find.text(ar.routineSafetyChipGrey), findsNothing);
    });

    test('Home and Profile no longer open RoutineSafetyScreen', () {
      for (final path in [
        'lib/ui/screens/home_screen.dart',
        'lib/ui/screens/profile_screen.dart',
      ]) {
        final src = File(path).readAsStringSync();
        expect(src.contains('RoutineSafetyScreen'), isFalse, reason: path);
        expect(src.contains('RoutineSafetyStatusChip'), isFalse, reason: path);
      }
      expect(
        File('lib/ui/screens/routine_safety_screen.dart').existsSync(),
        isTrue,
      );
    });
  });

  group('My-products tab', () {
    testWidgets('tab is offered and shows a CTA when no products routine',
        (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      expect(
        find.byKey(const Key('home_routine_source_switcher')),
        findsOneWidget,
      );
      await _tapTab(tester, en.homeRoutineSourceProducts);
      expect(
        find.byKey(const Key('home_products_routine_empty')),
        findsOneWidget,
      );
      expect(find.text(en.homeProductsRoutineEmptyBody), findsOneWidget);
      expect(find.byKey(const Key('home_products_empty_cta')), findsOneWidget);
    });

    testWidgets('empty products routine is never a blank tab', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        productsRoutine: homeRoutine(morning: const [], night: const []),
      );
      await _tapTab(tester, en.homeRoutineSourceProducts);
      expect(find.byKey(const Key('home_products_empty_cta')), findsOneWidget);
    });

    testWidgets('step count follows the selection (5 products, no cap)',
        (tester) async {
      final steps = [for (var i = 1; i <= 5; i++) 'Owned product $i'];
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        productsRoutine: homeRoutine(morning: steps, night: steps),
      );
      await _tapTab(tester, en.homeRoutineSourceProducts);
      for (final s in steps) {
        expect(find.textContaining(s), findsNWidgets(2), reason: s);
      }
      expect(find.byKey(const Key('home_products_routine_empty')), findsNothing);
    });

    testWidgets('back to profile tab shows the profile routine',
        (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      await _tapTab(tester, en.homeRoutineSourceProducts);
      await _tapTab(tester, en.homeRoutineSourceProfile);
      expect(find.byKey(const Key('home_products_routine_empty')), findsNothing);
    });
  });

  group('Daily update line', () {
    testWidgets('shown above the routine when a cycle phase drives it',
        (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(cyclePhase: 'luteal'),
        productsRoutine: homeRoutine(cyclePhase: 'luteal'),
      );
      expect(find.text(en.routineUpdatesNote), findsOneWidget);
      await _tapTab(tester, en.homeRoutineSourceProducts);
      expect(find.text(en.routineUpdatesNote), findsOneWidget);
    });

    testWidgets('hidden when nothing changes it (no cycle phase)',
        (tester) async {
      await pumpHome(tester, profileRoutine: homeRoutine());
      expect(find.byKey(const Key('home_routine_updates_note')), findsNothing);
    });
  });

  group('Care course readiness', () {
    testWidgets('0% with no products', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        careCourse: homeCareCourse(focusCategories: ['serums_treatments']),
      );
      expect(find.text(en.careCourseReadinessPercent(0)), findsOneWidget);
      expect(find.byKey(const Key('care_course_readiness_bar')), findsOneWidget);
    });

    testWidgets('50% and the sheet lists what is missing', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        careCourse: homeCareCourse(focusCategories: ['serums_treatments']),
        history: [
          _passed(1, 'cleansers_removers'),
          _passed(2, 'moisturizers_barrier'),
        ],
      );
      expect(find.text(en.careCourseReadinessPercent(50)), findsOneWidget);
      await tester.tap(find.byKey(const Key('care_course_readiness')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('care_course_readiness_missing_serums_treatments')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('care_course_readiness_missing_sun_care')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('care_course_readiness_missing_cleansers_removers')),
        findsNothing,
      );
      expect(find.text(en.careCourseReadinessScanCta), findsOneWidget);
    });

    testWidgets('100% shows the all-set line', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        careCourse: homeCareCourse(focusCategories: ['serums_treatments']),
        history: [
          _passed(1, 'cleansers_removers'),
          _passed(2, 'moisturizers_barrier'),
          _passed(3, 'sun_care'),
          _passed(4, 'serums_treatments'),
        ],
      );
      expect(find.text(en.careCourseReadinessPercent(100)), findsOneWidget);
      await tester.tap(find.byKey(const Key('care_course_readiness')));
      await tester.pumpAndSettle();
      expect(find.text(en.careCourseReadinessAllSet), findsOneWidget);
    });

    testWidgets('failed-check products do not count', (tester) async {
      await pumpHome(
        tester,
        profileRoutine: homeRoutine(),
        careCourse: homeCareCourse(),
        history: [
          ScanHistoryItem.fromJson(
            histRow(
              id: 7,
              label: 'Flagged',
              category: 'cleansers_removers',
              flagged: true,
            ),
          ),
        ],
      );
      expect(find.text(en.careCourseReadinessPercent(0)), findsOneWidget);
    });
  });

  testWidgets('Arabic mode: new Home copy has no English', (tester) async {
    await pumpHome(
      tester,
      locale: 'ar',
      profileRoutine: homeRoutine(cyclePhase: 'luteal'),
      careCourse: homeCareCourse(focusCategories: ['serums_treatments']),
      history: [_passed(1, 'cleansers_removers')],
    );
    for (final key in [
      'home_owned_products_cta',
      'home_routine_updates_note',
      'care_course_readiness',
    ]) {
      final texts = find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(Text),
      );
      final scope = texts.evaluate().isEmpty ? find.byKey(Key(key)) : texts;
      for (final t in tester.widgetList<Text>(scope)) {
        expect(_latin.hasMatch(t.data ?? ''), isFalse, reason: '$key: ${t.data}');
      }
    }
    await _tapTab(tester, ar.homeRoutineSourceProducts);
    expect(_latin.hasMatch(ar.homeProductsRoutineEmptyBody), isFalse);
    expect(find.text(ar.homeProductsRoutineEmptyBody), findsOneWidget);
  });
}
