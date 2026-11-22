import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_failure.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late File tempImage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempImage = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}p39_scan.jpg',
    );
    await tempImage.writeAsBytes([0xFF, 0xD8, 0xFF, 0x00]);
  });

  test('TimeoutException from API maps to timeout failure kind', () async {
    final api = _FakeApi(() async {
      throw TimeoutException('slow');
    });
    final provider = ScanProvider(apiService: api);
    provider.debugSetPickedImageForTest(tempImage);

    final ok = await provider.analyzeProduct('tok', languageCode: 'en');
    expect(ok, isFalse);
    expect(provider.isAnalyzing, isFalse);
    expect(provider.failureKind, ScanFailureKind.timeout);
    expect(provider.errorMessage, isNotNull);
    expect(provider.analysisResult, isNull);
    // Photo kept so the error UI can offer try-again / pick another.
    expect(provider.pickedImage, isNotNull);
  });

  test('needs_better_photo ApiException maps to final message (MAIN)', () async {
    final api = _FakeApi(() async {
      throw ApiException(
        'Hold steady',
        statusCode: 400,
        featureCode: 'needs_better_photo',
      );
    });
    final provider = ScanProvider(apiService: api);
    provider.debugSetPickedImageForTest(tempImage);

    final ok = await provider.analyzeProduct('tok', languageCode: 'en');
    expect(ok, isFalse);
    // SCAN-1 MAIN: legacy needs_better_photo → immediate final (no retake).
    expect(provider.failureKind, ScanFailureKind.backLabelExhausted);
    expect(provider.isAnalyzing, isFalse);
    final en = AppLocalizations(const Locale('en'));
    expect(provider.errorMessage, en.scanBackLabelFinalMessage);
  });

  test('failed analyze does not leave analyzing true', () async {
    final api = _FakeApi(() async {
      throw ApiException(
        'boom',
        statusCode: 500,
        featureCode: 'server_error_retry',
      );
    });
    final provider = ScanProvider(apiService: api);
    provider.debugSetPickedImageForTest(tempImage);
    await provider.analyzeProduct('tok', languageCode: 'en');
    expect(provider.isAnalyzing, isFalse);
    expect(provider.failureKind, ScanFailureKind.serverBusy);
  });

  test('clearImage removes error and photo so user is not stuck', () async {
    final api = _FakeApi(() async {
      throw ApiException(
        'busy',
        statusCode: 502,
        featureCode: 'server_busy',
      );
    });
    final provider = ScanProvider(apiService: api);
    provider.debugSetPickedImageForTest(tempImage);
    await provider.analyzeProduct('tok', languageCode: 'en');
    expect(provider.failureKind, isNotNull);
    provider.clearImage();
    expect(provider.pickedImage, isNull);
    expect(provider.failureKind, isNull);
    expect(provider.errorMessage, isNull);
  });
}
