import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_failure.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApi extends ApiService {
  _FakeApi(this._handler);

  final Future<Map<String, dynamic>> Function() _handler;

  @override
  Future<Map<String, dynamic>> uploadAndAnalyzeProduct({
    required String token,
    required File imageFile,
    String languageCode = 'ar',
  }) {
    return _handler();
  }

  @override
  Future<void> recordMissingProduct({
    required String token,
    String productName = '',
    String brand = '',
    String reason = 'back_label_unreadable',
    int failedAttempts = 2,
  }) async {}
}

Map<String, dynamic> _sampleGuidance(AppLocalizations l10n) => {
      'look_for': [
        {
          'ingredient_type': 'clear on-pack ingredients',
          'why': 'So you can scan before buying.',
        },
        {
          'ingredient_type': 'niacinamide',
          'why': 'Helps with the look of pores.',
        },
      ],
      'why': 'So you can scan before buying.',
      'scan_next': l10n.scanGuidanceScanNext,
      'category': 'general',
      'disclaimer': 'General educational guidance.',
    };

Future<ScanProvider> _failAnalyze(
  Future<Map<String, dynamic>> Function() handler,
  File image,
) async {
  final api = _FakeApi(handler);
  final scan = ScanProvider(apiService: api);
  scan.debugSetPickedImageForTest(image);
  final ok = await scan.analyzeProduct('tok', languageCode: 'en');
  expect(ok, isFalse);
  expect(scan.isAnalyzing, isFalse);
  expect(scan.failureKind, isNotNull);
  expect(scan.failureGuidance, isNotNull);
  expect(scan.failureGuidance!.hasContent, isTrue);
  return scan;
}

/// Widget surface matching ScanScreen failure keys (message/guidance/Retry).
Future<void> _pumpFailureUi(WidgetTester tester, ScanProvider scan) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<ScanProvider>.value(
      value: scan,
      child: MaterialApp(
        theme: SeraTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: Builder(
          builder: (context) {
            final l10n = AppLocalizations.of(context);
            final sp = context.watch<ScanProvider>();
            final guidance = sp.failureGuidance ?? ScanGuidance.generic(l10n);
            final lookFor = guidance.lookFor
                .map((e) => e.ingredientType.trim())
                .where((e) => e.isNotEmpty)
                .take(3)
                .toList();
            final scanNext = guidance.scanNext.trim().isNotEmpty
                ? guidance.scanNext.trim()
                : l10n.scanGuidanceScanNext;
            return Scaffold(
              body: Column(
                children: [
                  Text(
                    sp.errorMessage ?? l10n.scanAnalyzeError,
                    key: const Key('scan_failure_message'),
                  ),
                  ...lookFor.asMap().entries.map(
                        (e) => Text(
                          '• ${e.value}',
                          key: e.key == 0
                              ? const Key('scan_failure_look_for')
                              : Key('scan_failure_look_for_${e.key}'),
                        ),
                      ),
                  Text(scanNext, key: const Key('scan_failure_scan_next')),
                  FilledButton(
                    key: const Key('scan_failure_retry'),
                    onPressed: () {},
                    child: Text(l10n.scanTryAgain),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = AppLocalizations(const Locale('en'));
  late File tempImage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempImage = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}p46b_scan_ui.jpg',
    );
    await tempImage.writeAsBytes([0xFF, 0xD8, 0xFF, 0x00]);
  });

  testWidgets('timeout: message + guidance + Retry, no photo stuck',
      (tester) async {
    final scan = await _failAnalyze(() async {
      throw TimeoutException('slow');
    }, tempImage);
    expect(scan.failureKind, ScanFailureKind.timeout);
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.scanErrorTimeout), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_scan_next')), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_retry')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('500: message + guidance + Retry', (tester) async {
    final scan = await _failAnalyze(() async {
      throw ApiException(
        'boom',
        statusCode: 500,
        featureCode: 'server_error_retry',
        guidance: _sampleGuidance(en),
      );
    }, tempImage);
    expect(scan.failureKind, ScanFailureKind.serverBusy);
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.scanErrorServerBusy), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_retry')), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_scan_next')), findsOneWidget);
  });

  testWidgets('no network: message + guidance + Retry', (tester) async {
    final scan = await _failAnalyze(() async {
      throw DioException(
        requestOptions: RequestOptions(path: '/scan/analyze'),
        type: DioExceptionType.connectionError,
      );
    }, tempImage);
    expect(scan.failureKind, ScanFailureKind.noInternet);
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.scanErrorNoInternet), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_retry')), findsOneWidget);
    expect(find.byKey(const Key('scan_failure_scan_next')), findsOneWidget);
  });

  testWidgets('needs_better_photo: final message immediately (MAIN)', (tester) async {
    final api = _FakeApi(() async {
      throw ApiException(
        'Hold steady',
        statusCode: 400,
        featureCode: 'needs_better_photo',
        guidance: _sampleGuidance(en),
      );
    });
    final scan = ScanProvider(apiService: api);
    scan.debugSetPickedImageForTest(tempImage);
    final ok = await scan.analyzeProduct('tok', languageCode: 'en');
    expect(ok, isFalse);
    // SCAN-1 MAIN: no retake/guidance loop — final honest message.
    expect(scan.failureKind, ScanFailureKind.backLabelExhausted);
    expect(scan.failureGuidance, isNull);
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.scanBackLabelFinalMessage), findsOneWidget);
    expect(find.text(en.scanErrorUnclearPhoto), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('429 rate_limited: wait-a-minute, never bad-photo', (tester) async {
    final scan = await _failAnalyze(() async {
      throw ApiException(
        'Too many tries in one minute. Wait a minute and try again.',
        statusCode: 429,
        featureCode: 'rate_limited',
        guidance: _sampleGuidance(en),
      );
    }, tempImage);
    expect(scan.failureKind, ScanFailureKind.rateLimited);
    expect(scan.errorMessage, en.scanErrorRateLimited);
    expect(scan.errorMessage, isNot(en.scanErrorUnclearPhoto));
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.scanErrorRateLimited), findsOneWidget);
    expect(find.text(en.scanErrorUnclearPhoto), findsNothing);
    expect(find.byKey(const Key('scan_failure_retry')), findsOneWidget);
  });

  testWidgets('429 rate_limited_long: try-later, never wait-a-minute or bad-photo',
      (tester) async {
    final scan = await _failAnalyze(() async {
      throw ApiException(
        'Too many tries. Please try again a bit later.',
        statusCode: 429,
        featureCode: 'rate_limited_long',
        guidance: _sampleGuidance(en),
      );
    }, tempImage);
    expect(scan.failureKind, ScanFailureKind.rateLimitedLong);
    expect(scan.errorMessage, en.errorRateLimitedLong);
    await _pumpFailureUi(tester, scan);

    expect(find.text(en.errorRateLimitedLong), findsOneWidget);
    expect(find.text(en.scanErrorRateLimited), findsNothing);
    expect(find.text(en.scanErrorUnclearPhoto), findsNothing);
    expect(find.byKey(const Key('scan_failure_retry')), findsOneWidget);
  });

  test('client overall timeout constant is set (ends loading)', () {
    expect(kScanOverallTimeout.inSeconds, greaterThanOrEqualTo(30));
  });
}
