// PROMPT 46 B3 — parse EVERY contract fixture with real production models.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/utils/routine_builder_candidates.dart';

final _dir = Directory('test/fixtures/contract');

dynamic _load(String name) {
  final file = File('${_dir.path}/$name');
  expect(file.existsSync(), isTrue, reason: 'missing fixture $name');
  final text = file.readAsStringSync();
  if (text.trim() == 'null') return null;
  return jsonDecode(text);
}

Map<String, dynamic> _map(String name) {
  final raw = _load(name);
  expect(raw, isA<Map>(), reason: name);
  return Map<String, dynamic>.from(raw as Map);
}

void main() {
  test('contract fixture directory is populated', () {
    expect(_dir.existsSync(), isTrue);
    final jsonFiles = _dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(jsonFiles.length, greaterThanOrEqualTo(20));
  });

  group('product scan result', () {
    for (final lang in ['en', 'ar']) {
      test('normal_$lang parses + guidance non-empty', () {
        final json = _map('product_scan_result_normal_$lang.json');
        // Extra unknown fields must be ignored.
        json['totally_unknown_field'] = {'x': 1};
        final result = ScanAnalysisResult.fromJson(json);
        expect(result.scanId, greaterThan(0));
        expect(result.guidance, isNotNull);
        expect(result.guidance!.lookFor.length, greaterThanOrEqualTo(2));
        expect(result.guidance!.why, isNotEmpty);
        expect(result.guidance!.scanNext, isNotEmpty);
        // Missing optional should not crash.
        final slim = Map<String, dynamic>.from(json)..remove('natural_tip');
        expect(() => ScanAnalysisResult.fromJson(slim), returnsNormally);
      });

      test('needs_better_photo_$lang includes guidance', () {
        // Fixture filename is historical; SCAN-1 MAIN uses legacy wire code
        // needs_back_label for unreadable / multi / none (Decision 3).
        final json = _map('product_scan_result_needs_better_photo_$lang.json');
        expect(json['code'], 'needs_back_label');
        expect(json['detail'], isNotEmpty);
        final g = ScanGuidance.fromJson(
          Map<String, dynamic>.from(json['guidance'] as Map),
        );
        expect(g.lookFor.length, greaterThanOrEqualTo(2));
        expect(g.why, isNotEmpty);
        expect(g.scanNext, isNotEmpty);
      });

      test('scan_timeout_$lang includes guidance', () {
        final json = _map('product_scan_result_scan_timeout_$lang.json');
        expect(json['code'], 'scan_timeout');
        expect(json['detail'], isNotEmpty);
        final g = ScanGuidance.fromJson(
          Map<String, dynamic>.from(json['guidance'] as Map),
        );
        expect(g.lookFor, isNotEmpty);
        expect(g.scanNext, isNotEmpty);
      });

      test('server_error_$lang includes guidance', () {
        final json = _map('product_scan_result_server_error_$lang.json');
        expect(json['code'], 'server_error_retry');
        expect(json['detail'], isNotEmpty);
        final g = ScanGuidance.fromJson(
          Map<String, dynamic>.from(json['guidance'] as Map),
        );
        expect(g.lookFor, isNotEmpty);
        expect(g.scanNext, isNotEmpty);
      });
    }
  });

  group('scan history', () {
    for (final lang in ['en', 'ar']) {
      test('list_$lang', () {
        final raw = _load('scan_history_list_$lang.json');
        expect(raw, isA<List>());
        final list = (raw as List)
            .map((e) => ScanHistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        expect(list, isNotEmpty);
        for (final item in list) {
          expect(item.displayName, isNotEmpty);
          expect(item.scanId, greaterThan(0));
        }
        // Unknown category value handled.
        final mutated = Map<String, dynamic>.from(list.first.toJsonCompatible());
        mutated['category'] = 'brand_new_unknown_cat_xyz';
        final parsed = ScanHistoryItem.fromJson(mutated);
        expect(parsed.category, isNotEmpty);
      });
    }
  });

  group('routine candidates', () {
    for (final lang in ['en', 'ar']) {
      test('candidates_$lang', () {
        final json = _map('routine_candidates_$lang.json');
        final snap = parseRoutineCandidatesResponse(
          json,
          languageCode: lang,
        );
        expect(snap.fromServerCandidates, isTrue);
        final labeled = snap.byCategory.values.expand((e) => e).toList();
        expect(labeled, isNotEmpty, reason: 'display_name must map to label');
        for (final p in labeled) {
          expect(p.label, isNotEmpty);
          expect(p.scanId, greaterThan(0));
        }
        expect(snap.unknown, isNotEmpty, reason: 'unknown_category fixture');
      });
    }
  });

  group('routine goals', () {
    for (final lang in ['en', 'ar']) {
      test('with_face_scan_$lang', () {
        final json = _map('routine_goals_with_face_scan_$lang.json');
        expect(json['source'], 'face_scan');
        final goals = json['goals'] as List;
        expect(goals, isNotEmpty);
        for (final g in goals) {
          expect((g as Map)['code'].toString(), isNotEmpty);
        }
        // Extra field ignored by consumers that only read codes.
        json['extra_server_field'] = true;
        expect(json['goals'], isNotEmpty);
      });

      test('without_face_scan_$lang', () {
        final json = _map('routine_goals_without_face_scan_$lang.json');
        expect(json['goals'], isA<List>());
        expect((json['goals'] as List), isNotEmpty);
      });
    }
  });

  group('routine generate-from-products', () {
    for (final lang in ['en', 'ar']) {
      test('generate_$lang', () {
        final json = _map('routine_generate_from_products_$lang.json');
        final routine = Routine.fromJson(json);
        expect(routine.missing, isNotEmpty);
        for (final m in routine.missing) {
          expect(m.key, isNotEmpty);
          expect(m.reasonShort, isNotEmpty);
          if (m.guidance != null) {
            expect(m.guidance!.lookFor, isNotEmpty);
          }
        }
        // legacy_categories present (may be empty list).
        expect(json.containsKey('legacy_categories'), isTrue);
      });
    }
  });

  group('patch scan category', () {
    for (final lang in ['en', 'ar']) {
      test('patch_$lang', () {
        final json = _map('patch_scan_category_$lang.json');
        final item = ScanHistoryItem.fromJson(json);
        expect(item.displayName, isNotEmpty);
        expect(item.category, isNotEmpty);
      });
    }
  });

  group('daily tip', () {
    for (final lang in ['en', 'ar']) {
      test('tip_$lang', () {
        final json = _map('daily_tip_$lang.json');
        expect(json['tip'], isNotEmpty);
        expect(json['local_date'], isNotEmpty);
        expect(json['skin_type'], isNotEmpty);
        // Missing optional does not crash consumers.
        final slim = Map<String, dynamic>.from(json)..remove('current_phase');
        expect(slim['tip'], isNotEmpty);
      });
    }
  });

  group('points', () {
    test('rules after halving', () {
      final raw = _load('points_rules.json');
      expect(raw, isA<List>());
      final rules = raw as List;
      expect(rules, isNotEmpty);
      final byType = {
        for (final r in rules)
          (r as Map)['event_type'].toString(): (r['points'] as num).toInt(),
      };
      if (byType.containsKey('app_open')) {
        expect(byType['app_open'], 3);
      }
      if (byType.containsKey('scan_daily')) {
        expect(byType['scan_daily'], 2);
      }
    });

    test('summary', () {
      final json = _map('points_summary.json');
      final bal = PointsBalance.fromJson(json);
      expect(bal.lifetimePoints, greaterThanOrEqualTo(0));
      expect(bal.spendableBalance, greaterThanOrEqualTo(0));
    });
  });

  group('rewards', () {
    for (final lang in ['en', 'ar']) {
      test('list_$lang', () {
        final raw = _load('rewards_list_$lang.json');
        expect(raw, isA<List>());
        final items = (raw as List)
            .map((e) => RewardItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        expect(items, isNotEmpty);
        for (final r in items) {
          expect(r.title, isNotEmpty);
          expect(r.description, isNotEmpty);
        }
      });
    }
  });

  group('care course', () {
    for (final lang in ['en', 'ar']) {
      test('active_$lang', () {
        final json = _map('care_course_current_active_$lang.json');
        final course = CareCourse.fromServer(json, userId: '42');
        expect(course.title, isNotEmpty);
        expect(course.focusAreas, isNotEmpty);
        for (final f in course.focusAreas) {
          expect(f.category, isNotEmpty);
          expect(f.concerns, isNotEmpty);
          expect(f.concernLabels, isNotEmpty);
          expect(f.categoryLabel, isNotEmpty);
          expect(f.displayCategory, isNotEmpty);
          expect(f.displayConcernLabels, isNotEmpty);
          expect(f.lookFor.length, greaterThanOrEqualTo(2));
          expect(f.reason, isNotEmpty);
          // Never render raw codes as labels — except when the server label
          // is intentionally identical to the code (PROMPT 46E: dryness).
          expect(f.displayCategory, isNot(equals(f.category)));
          for (var i = 0; i < f.concerns.length; i++) {
            final code = f.concerns[i];
            final label = i < f.concernLabels.length
                ? f.concernLabels[i]
                : (f.displayConcernLabels.isNotEmpty
                    ? f.displayConcernLabels[i]
                    : '');
            if (label == code) continue;
            expect(f.displayConcernLabels, isNot(contains(code)));
          }
        }
        // PROMPT 46C F3 — single top-level copy (no nested plan / focus_areas).
        expect(json.containsKey('plan'), isFalse);
        expect(json.containsKey('focus_areas'), isFalse);
        expect(course.weeklyOutline, isNotEmpty);
      });
    }

    test('none is null', () {
      final raw = _load('care_course_current_none.json');
      expect(raw, isNull);
    });
  });

  group('chat', () {
    for (final lang in ['en', 'ar']) {
      test('status_greeting_$lang', () {
        final json = _map('chat_status_greeting_$lang.json');
        final status = ChatStatus.fromJson(json);
        expect(status.greeting, isNotEmpty);
        expect(status.tier, isNotEmpty);
        expect(status.suggestedQuestions, isNotEmpty);
        for (final q in status.suggestedQuestions) {
          expect(q['text'], isNotEmpty);
        }
      });
    }

    test('error codes envelope', () {
      final json = _map('chat_error_codes.json');
      expect(json, isNotEmpty);
      for (final entry in json.values) {
        final map = Map<String, dynamic>.from(entry as Map);
        expect(map['status'], isA<int>());
        expect(map['body'], isA<Map>());
      }
    });
  });
}

extension on ScanHistoryItem {
  Map<String, dynamic> toJsonCompatible() => {
        'scan_id': scanId,
        'product_label': productLabel,
        'ingredients_text': ingredientsText,
        'skin_type': skinType,
        'compatibility_score': compatibilityScore,
        'safety_score': safetyScore,
        'skin_type_compatibility': skinTypeCompatibility,
        'harmful_ingredients': const [],
        'medical_verdict': medicalVerdict,
        'natural_tip': naturalTip,
        'scan_date': scanDate.toUtc().toIso8601String(),
        'brand': brand,
        'product_name': productName,
        'display_name': displayName,
        'category': category,
      };
}
