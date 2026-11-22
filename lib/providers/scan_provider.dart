import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/scan_analysis_result.dart';
import '../models/scan_failure.dart';

/// Overall client-side bound for a product scan (PROMPT 39 / 46B).
const Duration kScanOverallTimeout = Duration(seconds: 60);

class ScanProvider extends ChangeNotifier {
  ScanProvider({ApiService? apiService, ImagePicker? imagePicker})
      : _apiService = apiService ?? ApiService(),
        _imagePicker = imagePicker ?? ImagePicker();

  final ApiService _apiService;
  final ImagePicker _imagePicker;

  File? _pickedImage;
  bool _isAnalyzing = false;
  ScanAnalysisResult? _analysisResult;
  String? _errorMessage;
  ScanFailureKind? _failureKind;
  ScanGuidance? _failureGuidance;
  int _backLabelFailedAttempts = 0;

  File? get pickedImage => _pickedImage;
  bool get isAnalyzing => _isAnalyzing;
  ScanAnalysisResult? get analysisResult => _analysisResult;
  String? get errorMessage => _errorMessage;
  ScanFailureKind? get failureKind => _failureKind;

  /// Guidance shown on the scan-failure result screen (PROMPT 46B).
  ScanGuidance? get failureGuidance => _failureGuidance;

  /// SCAN-1 — failed back-label photo attempts in this session.
  int get backLabelFailedAttempts => _backLabelFailedAttempts;
  bool get showBackLabelFinalMessage => _backLabelFailedAttempts >= 2;

  void _registerBackLabelFailure(AppLocalizations l10n) {
    _backLabelFailedAttempts += 1;
    if (_backLabelFailedAttempts >= 2) {
      _failureKind = ScanFailureKind.backLabelExhausted;
      _errorMessage = l10n.scanBackLabelFinalMessage;
      _failureGuidance = null;
    } else {
      _failureKind = ScanFailureKind.needsBackLabel;
      _errorMessage = l10n.scanErrorUnclearPhoto;
    }
  }

  Future<void> _recordMissingProductBestEffort(String token) async {
    try {
      await _apiService.recordMissingProduct(
        token: token,
        failedAttempts: _backLabelFailedAttempts,
      );
    } catch (_) {
      // Best-effort — final message already shown; do not block the girl.
    }
  }

  @visibleForTesting
  void debugRegisterBackLabelFailureForTest(AppLocalizations l10n) {
    _registerBackLabelFailure(l10n);
    notifyListeners();
  }

  Future<void> pickFromCamera() async {
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    final photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
    );

    if (photo != null) {
      _pickedImage = File(photo.path);
      _analysisResult = null;
      notifyListeners();
    }
  }

  Future<void> pickFromGallery() async {
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    final photo = await _imagePicker.pickImage(
      source: ImageSource.gallery,
    );

    if (photo != null) {
      _pickedImage = File(photo.path);
      _analysisResult = null;
      notifyListeners();
    }
  }

  Future<bool> analyzeProduct(String token, {String languageCode = 'ar'}) async {
    final image = _pickedImage;
    if (image == null || _isAnalyzing) {
      return false;
    }

    _isAnalyzing = true;
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    _analysisResult = null;
    notifyListeners();

    final l10n = AppLocalizations(Locale(languageCode));

    try {
      final response = await _apiService
          .uploadAndAnalyzeProduct(
            token: token,
            imageFile: image,
            languageCode: languageCode,
          )
          .timeout(kScanOverallTimeout);

      _analysisResult = ScanAnalysisResult.fromJson(response);
      // Always attach guidance for the UI (PROMPT 39 Part C).
      if (_analysisResult!.guidance == null ||
          !_analysisResult!.guidance!.hasContent) {
        _analysisResult = _analysisResult!.withGuidance(
          ScanGuidance.generic(l10n),
        );
      }
      return true;
    } on TimeoutException {
      _failureKind = ScanFailureKind.timeout;
      _errorMessage = _failureKind!.message(l10n);
      _failureGuidance = ScanGuidance.generic(l10n);
      return false;
    } on ApiException catch (error) {
      _failureKind = _classifyApiException(error);
      if (error.isFeatureLocked) {
        _errorMessage = error.featureCode ?? error.message;
      } else if (_failureKind == ScanFailureKind.needsBackLabel ||
          _failureKind == ScanFailureKind.unclearPhoto) {
        _registerBackLabelFailure(l10n);
        if (_failureKind == ScanFailureKind.backLabelExhausted) {
          unawaited(_recordMissingProductBestEffort(token));
          // Honest no-verdict — no retake tips.
          _failureGuidance = null;
        } else {
          _failureGuidance = _guidanceFromError(error, l10n);
        }
      } else {
        _errorMessage = l10n.localizeServerMessage(
          error.message,
          statusCode: error.statusCode,
        );
        // Prefer classified plain words when we know the kind.
        if (_failureKind != ScanFailureKind.generic) {
          _errorMessage = _failureKind!.message(l10n);
        }
        _failureGuidance = _guidanceFromError(error, l10n);
      }
      return false;
    } on DioException catch (error) {
      _failureKind = _classifyDio(error);
      _errorMessage = _failureKind!.message(l10n);
      _failureGuidance = ScanGuidance.generic(l10n);
      return false;
    } catch (_) {
      _failureKind = ScanFailureKind.generic;
      _errorMessage = l10n.scanAnalyzeError;
      _failureGuidance = ScanGuidance.generic(l10n);
      return false;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  ScanGuidance _guidanceFromError(ApiException error, AppLocalizations l10n) {
    final raw = error.guidance;
    if (raw != null) {
      final parsed = ScanGuidance.fromJson(raw);
      if (parsed.hasContent) {
        return parsed;
      }
    }
    return ScanGuidance.generic(l10n);
  }

  ScanFailureKind _classifyApiException(ApiException error) {
    final code = (error.featureCode ?? error.message).toLowerCase();
    final msg = error.message.toLowerCase();
    // Rate limit must never look like a bad photo.
    if (code.contains('rate_limited_long')) {
      return ScanFailureKind.rateLimitedLong;
    }
    if (error.statusCode == 429 ||
        code.contains('rate_limited') ||
        error.isRateLimited) {
      return ScanFailureKind.rateLimited;
    }
    if (code.contains('needs_back_label') ||
        code.contains('needs_better_photo') ||
        code.contains('empty_image') ||
        (msg.contains('ingredient') && msg.contains('photo')) ||
        msg.contains('inci') ||
        msg.contains('hold steady')) {
      return ScanFailureKind.needsBackLabel;
    }
    if (code.contains('scan_timeout') || code.contains('timeout')) {
      return ScanFailureKind.timeout;
    }
    if (error.isServerError ||
        error.statusCode == 502 ||
        error.statusCode == 503 ||
        error.statusCode == 504 ||
        code.contains('server_busy') ||
        code.contains('server_error')) {
      return ScanFailureKind.serverBusy;
    }
    return ScanFailureKind.generic;
  }

  ScanFailureKind _classifyDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ScanFailureKind.timeout;
      case DioExceptionType.connectionError:
        return ScanFailureKind.noInternet;
      default:
        final status = error.response?.statusCode ?? 0;
        if (status == 429) {
          return ScanFailureKind.rateLimited;
        }
        if (status == 502 || status == 503 || status == 504) {
          return ScanFailureKind.serverBusy;
        }
        return ScanFailureKind.generic;
    }
  }

  void clearError() {
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    // Keep back-label attempt count across clearError so retakes accumulate.
    notifyListeners();
  }

  /// Test seam — set a picked image without the image picker.
  @visibleForTesting
  void debugSetPickedImageForTest(File file) {
    _pickedImage = file;
    _analysisResult = null;
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    notifyListeners();
  }

  void clearImage() {
    _pickedImage = null;
    _analysisResult = null;
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    notifyListeners();
  }

  void reset() {
    _pickedImage = null;
    _isAnalyzing = false;
    _analysisResult = null;
    _errorMessage = null;
    _failureKind = null;
    _failureGuidance = null;
    _backLabelFailedAttempts = 0;
    notifyListeners();
  }
}
