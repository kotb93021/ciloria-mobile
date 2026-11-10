import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/providers/care_course_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('l10n course strings have no TODO(expert-review)', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(
      en.careCourseScreenTitle.toLowerCase(),
      isNot(contains('todo(expert-review')),
    );
    expect(ar.careCourseScreenTitle, isNot(contains('TODO(expert-review')));
  });

  test('app_localizations.dart source has no TODO(expert-review)', () {
    final src = File('lib/l10n/app_localizations.dart').readAsStringSync();
    expect(src.toLowerCase(), isNot(contains('todo(expert-review')));
  });

  test('care_course_planner.dart is deleted', () {
    expect(File('lib/utils/care_course_planner.dart').existsSync(), isFalse);
  });

  test('one-time migration clears locally planned courses', () async {
    SharedPreferences.setMockInitialValues({
      'care_course_u1': jsonEncode({
        'userId': 'u1',
        'kind': 'care',
        'title': 'Local plan',
        'startedAt': DateTime.now().toIso8601String(),
        'endsAt':
            DateTime.now().add(const Duration(days: 28)).toIso8601String(),
        'durationWeeks': 4,
        'focusAreas': [],
        'weeklyOutline': [],
        'disclaimer': 'x',
        'goalLabels': ['acne'],
        'faceScanId': 1,
        'baselineOverall': 6,
        'stopped': false,
      }),
    });
    final provider = CareCourseProvider();
    await provider.ensureServerMigration();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kCareCourseServerMigrationFlag), isTrue);
    expect(prefs.getString('care_course_u1'), isNull);
  });

  test('CareCourse.fromServer parses focus category+concern+look_for', () {
    final course = CareCourse.fromServer(
      {
        'id': 9,
        'type': 'care',
        'status': 'active',
        'start_at': '2026-11-10T00:00:00',
        'duration_weeks': 6,
        'duration_days': 42,
        'title': 'Care course',
        'focus': [
          {
            'category': 'serums_treatments',
            'concern': 'acne',
            'reason': 'Because the scan pointed here.',
            'look_for': [
              'Niacinamide — helps calm look of marks',
              'Gentle texture',
            ],
            'duration_days': 42,
          }
        ],
        'weekly_outline': [
          {
            'week': 1,
            'title': 'Gentle adaptation',
            'bullets': ['Keep cleanser steady'],
          }
        ],
        'disclaimer': 'General guidance',
        'linked_face_scan_id': 3,
      },
      userId: 'u1',
    );
    expect(course.id, 9);
    expect(course.kind, CareCourseKind.care);
    expect(course.focusAreas.first.category, 'serums_treatments');
    expect(course.focusAreas.first.concern, 'acne');
    expect(course.focusAreas.first.lookFor.length, greaterThanOrEqualTo(2));
    expect(course.durationDays, 42);
  });

  test('kindForScore thresholds', () {
    expect(CareCourse.kindForScore(8), CareCourseKind.care);
    expect(CareCourse.kindForScore(8.9), CareCourseKind.care);
    expect(CareCourse.kindForScore(9), CareCourseKind.maintenance);
    expect(CareCourse.kindForScore(10), CareCourseKind.maintenance);
  });
}
