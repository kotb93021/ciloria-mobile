// PROMPT 55D STEP 2 — new app always sends include_all_scans=true (fail-first).
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generateRoutineFromProducts body includes include_all_scans true',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    Map<String, dynamic>? captured;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = options.data;
          if (data is Map) {
            captured = Map<String, dynamic>.from(data);
          }
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'skin_type': 'oily',
                'morning_steps': <String>[],
                'night_steps': <String>[],
                'expert_advice': '',
                'missing_essential_steps': <String>[],
              },
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final api = ApiService(dio: dio);
    await api.generateRoutineFromProducts(
      token: 't',
      products: const ['A'],
      productIds: const [1],
      languageCode: 'en',
    );
    expect(captured, isNotNull);
    expect(captured!['include_all_scans'], isTrue);
  });

  test('fetchRoutineFromProductsCandidates query includes include_all_scans',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    Map<String, dynamic>? query;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          query = Map<String, dynamic>.from(options.queryParameters);
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'categories': <String, dynamic>{},
                'unknown_category': <dynamic>[],
                'excluded_count': 0,
              },
              statusCode: 200,
            ),
          );
        },
      ),
    );
    final api = ApiService(dio: dio);
    await api.fetchRoutineFromProductsCandidates(
      token: 't',
      languageCode: 'en',
    );
    expect(query, isNotNull);
    expect(query!['include_all_scans'], anyOf(true, 'true', 1, '1'));
  });

  test('guard: api_service routine calls always send include_all_scans', () {
    final src = File('lib/data/api_service.dart').readAsStringSync();
    // Both call sites must mention include_all_scans.
    final candidatesBlock = src.contains('/routine/from-products/candidates');
    final generateBlock = src.contains("'/routine/from-products'") ||
        src.contains('"/routine/from-products"');
    expect(candidatesBlock, isTrue);
    expect(generateBlock, isTrue);
    expect(
      src.contains("'include_all_scans'") ||
          src.contains('"include_all_scans"') ||
          src.contains('include_all_scans:'),
      isTrue,
      reason: 'api_service must send include_all_scans on routine calls',
    );
    // Must appear at least twice (candidates query + generate body).
    final count = RegExp(r'include_all_scans').allMatches(src).length;
    expect(count, greaterThanOrEqualTo(2));
  });
}
