import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/ingredient_conflict.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/ui/widgets/ingredient_conflict_banner.dart';

void main() {
  testWidgets('conflict banner shows guidance message and footer', (tester) async {
    const conflict = IngredientConflict(
      severity: 'medium',
      message:
          'سيروم سي وريتينول ممكن يتستخدموا في نفس الروتين، بس الأحسن في أوقات مختلفة: سيروم سي الصبح وريتينول بالليل.',
      productA: 'سيروم سي',
      productB: 'ريتينول',
      conflictingWith: 'ريتينول',
      familyA: 'فيتامين C',
      familyB: 'ريتينول',
      reason: '',
      sameProduct: false,
      guidance: 'separate_am_pm',
      footer: 'دي نصيحة عامة، ومش بديل لرأي دكتور الجلدية.',
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: const Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: IngredientConflictBannerList(conflicts: [conflict]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(conflict.message), findsOneWidget);
    expect(find.text(conflict.footer), findsOneWidget);
  });

  test('history item keeps ingredient_conflicts for reopen', () {
    final item = ScanHistoryItem.fromJson({
      'scan_id': 9,
      'product_label': 'VitC',
      'ingredients_text': 'ascorbic acid',
      'skin_type': 'oily',
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': 'ok',
      'recommended_alternatives': [],
      'natural_tip': '',
      'scan_date': '2026-10-24T00:00:00',
      'ingredient_conflicts': [
        {
          'severity': 'medium',
          'guidance': 'separate_am_pm',
          'message': 'a وb ممكن يتستخدموا في نفس الروتين، بس الأحسن في أوقات مختلفة: a الصبح وb بالليل.',
          'product_a': 'a',
          'product_b': 'b',
          'conflicting_with': 'b',
          'family_a': 'Vit C',
          'family_b': 'Ret',
          'reason': 'x',
          'same_product': false,
          'footer': 'دي نصيحة عامة، ومش بديل لرأي دكتور الجلدية.',
          'reviewed_by_expert': false,
        },
      ],
    });

    final result = item.toAnalysisResult();
    expect(result.ingredientConflicts, hasLength(1));
    expect(result.ingredientConflicts.first.guidance, 'separate_am_pm');
    expect(
      result.ingredientConflicts.first.footer,
      'دي نصيحة عامة، ومش بديل لرأي دكتور الجلدية.',
    );
  });
}
