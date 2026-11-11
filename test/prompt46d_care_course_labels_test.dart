import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/providers/care_course_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/care_course_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _fixture(String name) {
  final raw = File('test/fixtures/contract/$name').readAsStringSync();
  return jsonDecode(raw) as Map<String, dynamic>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'care course screen shows category_label + concern_labels, never raw codes',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final json = _fixture('care_course_current_active_ar.json');
      final course = CareCourse.fromServer(json, userId: '42');
      final care = CareCourseProvider();
      care.debugSetCourseForTest(course);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CareCourseProvider>.value(value: care),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ar'), Locale('en')],
            home: const CareCourseScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final area in course.focusAreas) {
        expect(find.text(area.displayCategory), findsWidgets);
        expect(find.text(area.category), findsNothing);
        for (final label in area.displayConcernLabels) {
          expect(find.text(label), findsWidgets);
        }
        for (final code in area.concerns) {
          expect(find.text(code), findsNothing);
        }
      }
      final week = course.thisWeekOutline ?? course.weeklyOutline.first;
      expect(find.text(week.title), findsOneWidget);
      for (final b in week.bullets) {
        expect(find.textContaining(b.split('—').first.trim()), findsWidgets);
      }
    },
  );

  test('fromServer parses concerns + concern_labels lists', () {
    final json = _fixture('care_course_current_active_en.json');
    final course = CareCourse.fromServer(json, userId: '7');
    expect(course.focusAreas, isNotEmpty);
    final first = course.focusAreas.first;
    expect(first.concerns, isNotEmpty);
    expect(first.concernLabels, isNotEmpty);
    expect(first.displayCategory, isNot(equals(first.category)));
  });
}
