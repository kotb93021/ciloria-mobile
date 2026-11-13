// PROMPT 54 Step 6 — care course readiness formula.
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/utils/care_course_readiness.dart';

import 'prompt54_builder_harness.dart';
import 'prompt54_home_harness.dart';

ScanHistoryItem _row(int id, String cat, {bool flagged = false}) =>
    ScanHistoryItem.fromJson(
      histRow(id: id, label: 'P$id', category: cat, flagged: flagged),
    );

void main() {
  group('readinessPercent', () {
    test('0%', () => expect(readinessPercent(0, 4), 0));
    test('50%', () => expect(readinessPercent(2, 4), 50));
    test('70%', () => expect(readinessPercent(7, 10), 70));
    test('100%', () => expect(readinessPercent(4, 4), 100));
    test('rounding', () {
      expect(readinessPercent(1, 3), 33);
      expect(readinessPercent(2, 3), 67);
      expect(readinessPercent(5, 7), 71);
      expect(readinessPercent(1, 8), 13);
    });
    test('nothing required is 0, never a division error', () {
      expect(readinessPercent(0, 0), 0);
    });
    test('covered is clamped to required', () {
      expect(readinessPercent(9, 4), 100);
    });
  });

  group('computeCareCourseReadiness', () {
    test('REQUIRED = focus categories + the 3 core ones, no duplicates', () {
      final course = homeCareCourse(
        focusCategories: ['serums_treatments', 'moisturizers_barrier'],
      );
      expect(careCourseRequiredCategories(course), [
        'serums_treatments',
        'moisturizers_barrier',
        'cleansers_removers',
        'sun_care',
      ]);
    });

    test('no products: 0% and every category missing', () {
      final r = computeCareCourseReadiness(
        homeCareCourse(focusCategories: ['serums_treatments']),
        const [],
      );
      expect(r.percent, 0);
      expect(r.missing, hasLength(4));
      expect(r.isComplete, isFalse);
    });

    test('50%', () {
      final r = computeCareCourseReadiness(
        homeCareCourse(focusCategories: ['serums_treatments']),
        [_row(1, 'cleansers_removers'), _row(2, 'sun_care')],
      );
      expect(r.percent, 50);
      expect(r.missing, ['serums_treatments', 'moisturizers_barrier']);
    });

    test('100%', () {
      final r = computeCareCourseReadiness(
        homeCareCourse(focusCategories: ['serums_treatments']),
        [
          _row(1, 'cleansers_removers'),
          _row(2, 'sun_care'),
          _row(3, 'moisturizers_barrier'),
          _row(4, 'serums_treatments'),
        ],
      );
      expect(r.percent, 100);
      expect(r.isComplete, isTrue);
    });

    test('rounding on a real course: 2 of 3 core = 67%', () {
      final r = computeCareCourseReadiness(
        homeCareCourse(),
        [_row(1, 'cleansers_removers'), _row(2, 'sun_care')],
      );
      expect(r.percent, 67);
    });

    test('failed-check and off-course products do not count', () {
      final r = computeCareCourseReadiness(
        homeCareCourse(),
        [
          _row(1, 'cleansers_removers', flagged: true),
          _row(2, 'eye_care'),
          _row(3, 'sun_care'),
          _row(4, 'sun_care'),
        ],
      );
      expect(r.covered, {'sun_care'});
      expect(r.percent, 33);
    });
  });
}
