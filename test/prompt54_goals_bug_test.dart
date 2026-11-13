// PROMPT 54 Step 0d / Step 2 — goals: up to 3 really selectable.
//
// Root cause: the care-course entry pre-fills `course.goalLabels` (display
// labels such as «الحبوب») into the selected set. They never match a chip id,
// so they are invisible but still count toward the 3-goal limit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';

import 'prompt54_builder_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('care-course prefill labels do not block picking 3 goals',
      (tester) async {
    await pumpBuilder(
      tester,
      locale: 'ar',
      prefillGoals: const ['الحبوب', 'الجفاف'],
      history: passedRows(2),
    );
    expect(selectedGoalCount(tester), lessThanOrEqualTo(2));
    for (final id in ['clearer_look', 'even_tone', 'soft_glow', 'hydration']) {
      final chip = tester.widget<FilterChip>(find.byKey(Key('owned_goal_$id')));
      if (chip.selected) continue;
      if (selectedGoalCount(tester) >= 3) break;
      await tester.tap(find.byKey(Key('owned_goal_$id')));
      await tester.pump();
    }
    expect(selectedGoalCount(tester), 3);
  });

  testWidgets('no prefill: 3 goals work, 4th shows a gentle limit message',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    await pumpBuilder(tester, history: passedRows(1));
    for (final id in ['clearer_look', 'even_tone', 'soft_glow']) {
      await tester.tap(find.byKey(Key('owned_goal_$id')));
      await tester.pump();
    }
    expect(selectedGoalCount(tester), 3);
    await tester.tap(find.byKey(const Key('owned_goal_hydration')));
    await tester.pump();
    expect(selectedGoalCount(tester), 3);
    expect(find.text(en.ownedProductsGoalsLimitReached), findsOneWidget);
  });
}
