import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/scan_analysis_result.dart';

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

  File? get pickedImage => _pickedImage;
  bool get isAnalyzing => _isAnalyzing;
  ScanAnalysisResult? get analysisResult => _analysisResult;
  String? get errorMessage => _errorMessage;

  Future<void> pickFromCamera() async {
    _errorMessage = null;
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
    notifyListeners();

    try {
      final response = await _apiService.uploadAndAnalyzeProduct(
        token: token,
        imageFile: image,
        languageCode: languageCode,
      );

      _analysisResult = ScanAnalysisResult.fromJson(response);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.isFeatureLocked
          ? (error.featureCode ?? error.message)
          : AppLocalizations(Locale(languageCode)).localizeServerMessage(
              error.message,
              statusCode: error.statusCode,
            );
      return false;
    } catch (_) {
      _errorMessage =
          AppLocalizations(Locale(languageCode)).scanAnalyzeError;
      return false;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void clearImage() {
    _pickedImage = null;
    _analysisResult = null;
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _pickedImage = null;
    _isAnalyzing = false;
    _analysisResult = null;
    _errorMessage = null;
    notifyListeners();
  }
}
