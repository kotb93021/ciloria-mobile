import 'dart:io';



import 'package:dio/dio.dart';

import 'package:flutter/material.dart';



import '../l10n/app_localizations.dart';
import '../models/ingredient_conflict.dart';
import '../models/points_models.dart';



class ApiService {

  ApiService({Dio? dio})

      : _dio = dio ??

            Dio(

              BaseOptions(

                baseUrl: baseUrl,

                connectTimeout: const Duration(seconds: 30),

                receiveTimeout: const Duration(seconds: 30),

                headers: const {

                  'Content-Type': 'application/json',

                  'Accept': 'application/json',

                },

              ),

            );



  static const String baseUrl = 'https://nadara-core-production.up.railway.app';



  final Dio _dio;



  AppLocalizations _l10n(String languageCode) =>

      AppLocalizations(Locale(languageCode));



  Future<Map<String, dynamic>> login({

    required String email,

    required String password,

    String languageCode = 'ar',

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final response = await _dio.post<Map<String, dynamic>>(

        '/login',

        data: {

          'email': email.trim(),

          'password': password,

        },

      );



      final data = response.data;

      if (data == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }



      return data;

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.errorLoginFailed,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String languageCode = 'ar',
    String? country,
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/register',
        data: {
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
          'language': languageCode,
          if (country != null && country.trim().isNotEmpty)
            'country': country.trim().toUpperCase(),
        },
      );
      if (response.data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorRegisterFailed,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<String> forgotPassword({
    required String email,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/forgot-password',
        data: {
          'email': email.trim(),
          'language': languageCode,
        },
      );
      return (response.data?['message'] as String?) ??
          l10n.forgotPasswordSentMessage;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorUnexpected,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<String> resetPassword({
    required String token,
    required String newPassword,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/reset-password',
        data: {
          'token': token,
          'new_password': newPassword,
        },
      );
      return (response.data?['message'] as String?) ??
          l10n.resetPasswordSuccess;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.resetPasswordError,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<String> resendVerification({
    required String email,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/resend-verification',
        data: {
          'email': email.trim(),
          'language': languageCode,
        },
      );
      return (response.data?['message'] as String?) ??
          l10n.resendVerificationSent;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorUnexpected,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<bool> fetchEmailVerified({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/auth/verification-status',
        options: _authOptions(token),
      );
      return response.data?['email_verified'] == true;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorUnexpected,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<void> syncUserCountry({
    required String token,
    required String country,
    String source = 'device_region',
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/v1/me/country',
        data: {
          'country': country.trim().toUpperCase(),
          'source': source,
        },
        options: _authOptions(token),
      );
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorUnexpected,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<void> syncUserLanguage({
    required String token,
    required String language,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    final code = language.trim().toLowerCase();
    if (code.isEmpty) {
      return;
    }
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/v1/me/language',
        data: {'language': code},
        options: _authOptions(token),
      );
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.errorUnexpected,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }



  Future<Map<String, dynamic>?> getSkinProfile(

    String token, {

    String languageCode = 'ar',

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final response = await _dio.get<Map<String, dynamic>>(

        '/profile',

        options: _authOptions(token),

      );



      return response.data;

    } on DioException catch (error) {

      if (error.response?.statusCode == 404) {

        return null;

      }



      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.errorFetchProfile,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }



  Future<Map<String, dynamic>> createSkinProfile({

    required String token,

    required Map<String, dynamic> data,

    String languageCode = 'ar',

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final payload = Map<String, dynamic>.from(data);
      if (!payload.containsKey('language')) {
        payload['language'] = languageCode;
      }

      final response = await _dio.post<Map<String, dynamic>>(

        '/profile',

        data: payload,

        options: _authOptions(token),

      );



      final responseData = response.data;

      if (responseData == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }



      return responseData;

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.errorSaveProfile,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }



  Future<Map<String, dynamic>> generateRoutine({

    required String token,

    required String skinConcern,

    String languageCode = 'ar',

    bool forLanguageChange = false,

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final response = await _dio.post<Map<String, dynamic>>(

        '/routine/generate',

        data: {

          'skin_concern': skinConcern,

          'language': languageCode,

          'for_language_change': forLanguageChange,

        },

        options: _authOptions(token),

      );



      final responseData = response.data;

      if (responseData == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }



      return responseData;

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.errorGenerateRoutine,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }



  Future<Map<String, dynamic>> generateRoutineFromProducts({

    required String token,

    required List<String> products,

    String languageCode = 'ar',

    bool forLanguageChange = false,

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final response = await _dio.post<Map<String, dynamic>>(

        '/routine/from-products',

        data: {

          'products': products,

          'language': languageCode,

          'for_language_change': forLanguageChange,

        },

        options: _authOptions(token),

      );



      final responseData = response.data;

      if (responseData == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }



      return responseData;

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.routineFromProductsError,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }

  Future<Map<String, dynamic>> fetchRoutineDailyCompletion({
    required String token,
    String languageCode = 'ar',
    String? date,
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final query = <String, dynamic>{};
      if (date != null && date.isNotEmpty) {
        query['date'] = date;
      }
      final response = await _dio.get<Map<String, dynamic>>(
        '/routine/daily-completion',
        queryParameters: query.isEmpty ? null : query,
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  Future<Map<String, dynamic>> upsertRoutineDailyCompletion({
    required String token,
    required String slot,
    required bool completed,
    String languageCode = 'ar',
    String? date,
    int? utcOffsetMinutes,
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/routine/daily-completion',
        data: {
          'slot': slot,
          'completed': completed,
          if (date != null && date.isNotEmpty) 'date': date,
          if (utcOffsetMinutes != null) 'utc_offset_minutes': utcOffsetMinutes,
        },
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  Future<Map<String, dynamic>> submitSupportRequest({
    required String token,
    required String subject,
    required String body,
    required String contactEmail,
    String appVersion = '',
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/support/contact',
        data: {
          'subject': subject,
          'body': body,
          'contact_email': contactEmail,
          'app_version': appVersion,
        },
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.supportSendError,
      );
    }
  }



  Future<String> getTodayInsight({
    required String token,
    String languageCode = 'ar',
    double? temperature,
    double? humidity,
    double? uvIndex,
    String? weatherCondition,
  }) async {
    final l10n = _l10n(languageCode);

    try {
      final query = <String, dynamic>{
        'language': languageCode,
      };
      if (temperature != null) {
        query['temperature'] = temperature;
      }
      if (humidity != null) {
        query['humidity'] = humidity;
      }
      if (uvIndex != null) {
        query['uv_index'] = uvIndex;
      }
      final condition = weatherCondition?.trim();
      if (condition != null && condition.isNotEmpty) {
        query['weather_condition'] = condition;
      }

      final response = await _dio.get<Map<String, dynamic>>(
        '/insights/today',
        queryParameters: query,
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }

      final tip = data['tip'];
      if (tip is! String || tip.trim().isEmpty) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }

      return tip.trim();
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.dailyTipLoadError,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }



  Future<List<Map<String, dynamic>>> getScanHistory({

    required String token,

    String languageCode = 'ar',

    int limit = 50,

    int? days,

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final query = <String, dynamic>{
        'limit': limit,
        'days': ?days,
      };

      final response = await _dio.get<List<dynamic>>(

        '/scan/history',

        queryParameters: query,

        options: _authOptions(token),

      );

      final data = response.data;

      if (data == null) {

        return [];

      }

      return data.whereType<Map<String, dynamic>>().toList();

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.scanHistoryLoadError,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }



  Future<Map<String, dynamic>> getScanHistoryItem({

    required String token,

    required int scanId,

    String languageCode = 'ar',

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final response = await _dio.get<Map<String, dynamic>>(

        '/scan/history/$scanId',

        options: _authOptions(token),

      );

      final data = response.data;

      if (data == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }

      return data;

    } on DioException catch (error) {

      throw ApiException(

        _extractErrorMessage(

          error,

          l10n: l10n,

          fallback: l10n.scanHistoryLoadError,

        ),

        statusCode: error.response?.statusCode,

      );

    }

  }



  Future<Map<String, dynamic>> uploadAndAnalyzeProduct({

    required String token,

    required File imageFile,

    String languageCode = 'ar',

  }) async {

    final l10n = _l10n(languageCode);

    try {

      final fileName = imageFile.path.split(Platform.pathSeparator).last;

      final formData = FormData.fromMap({

        'image': await MultipartFile.fromFile(

          imageFile.path,

          filename: fileName,

        ),

        'language': languageCode,

      });



      final response = await _dio.post<Map<String, dynamic>>(

        '/scan/analyze',

        data: formData,

        options: Options(

          headers: {

            'Authorization': 'Bearer $token',

          },

          receiveTimeout: const Duration(seconds: 120),

          sendTimeout: const Duration(seconds: 60),

        ),

      );



      final responseData = response.data;

      if (responseData == null) {

        throw ApiException(l10n.errorInvalidServerResponse);

      }



      return responseData;

    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorAnalyzeProduct,
      );
    }
  }



  Future<Map<String, dynamic>> createPaymobCheckout({
    required String token,
    required int userId,
    required String planType,
    String billingPeriod = 'monthly',
    String paymentMethod = 'card',
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/payments/create-checkout',
        data: {
          'user_id': userId,
          'plan_type': planType,
          'billing_period': billingPeriod,
          'payment_method': paymentMethod,
        },
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.subscriptionCheckoutError,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  /// Redeems a promo/beta code entirely server-side. The server is the only
  /// source of truth: it validates the code, checks it wasn't redeemed
  /// before, and — if valid — activates the subscription in the database.
  Future<Map<String, dynamic>> redeemPromoCode({
    required String token,
    required String code,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/promo/redeem',
        data: {'code': code},
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.subscriptionPromoInvalid,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>> fetchSubscriptionStatus({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/payments/subscription-status',
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw ApiException(
        _extractErrorMessage(
          error,
          l10n: l10n,
          fallback: l10n.subscriptionStatusError,
        ),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<ConflictCheckResult> checkIngredientConflicts({
    required String token,
    required List<Map<String, String>> products,
    bool includeScanHistory = false,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/conflicts/check',
        data: {
          'products': products
              .map(
                (p) => {
                  'name': p['name'] ?? '',
                  'ingredients_text': p['ingredients_text'] ?? '',
                },
              )
              .toList(),
          'language': languageCode,
          'include_scan_history': includeScanHistory,
        },
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      final conflictsRaw = data['conflicts'];
      final basicRaw =
          data['conflicts_basic'] ?? data['ingredient_conflicts_basic'];
      final conflicts = conflictsRaw is List
          ? conflictsRaw
              .whereType<Map>()
              .map(
                (e) => IngredientConflict.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : <IngredientConflict>[];
      final basic = basicRaw is List
          ? basicRaw
              .whereType<Map>()
              .map(
                (e) => IngredientConflictBasic.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : <IngredientConflictBasic>[];
      final isVip = data['is_vip'] == true || data['is_luxury'] == true;
      final checkedCount = data['checked_count'] is int
          ? data['checked_count'] as int
          : int.tryParse('${data['checked_count']}') ?? 0;
      final skippedCount = data['skipped_count'] is int
          ? data['skipped_count'] as int
          : int.tryParse('${data['skipped_count']}') ?? 0;
      final skippedRaw = data['skipped_names'];
      final skippedNames = skippedRaw is List
          ? skippedRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : <String>[];
      return ConflictCheckResult(
        conflicts: conflicts,
        conflictsBasic: basic,
        isVip: isVip,
        checkedCount: checkedCount,
        skippedCount: skippedCount,
        skippedNames: skippedNames,
      );
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.conflictCheckerLuxuryOnly,
      );
    }
  }

  Future<Map<String, dynamic>> analyzeFaceScan({
    required String token,
    required File imageFile,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final formData = FormData.fromMap({
        'language': languageCode,
        'image': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.isNotEmpty
              ? imageFile.uri.pathSegments.last
              : 'face.jpg',
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/face-scan/analyze',
        data: formData,
        options: _authOptions(token).copyWith(
          sendTimeout: const Duration(seconds: 90),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.faceScanError,
      );
    }
  }

  Future<Map<String, dynamic>> analyzeFaceShape({
    required String token,
    required File imageFile,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final formData = FormData.fromMap({
        'language': languageCode,
        'image': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.isNotEmpty
              ? imageFile.uri.pathSegments.last
              : 'face.jpg',
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/face-shape',
        data: formData,
        options: _authOptions(token).copyWith(
          sendTimeout: const Duration(seconds: 90),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.faceShapeError,
      );
    }
  }

  Future<Map<String, dynamic>> analyzeSkinType({
    required String token,
    required File imageFile,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final formData = FormData.fromMap({
        'language': languageCode,
        'image': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.isNotEmpty
              ? imageFile.uri.pathSegments.last
              : 'face.jpg',
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/skin-type/analyze',
        data: formData,
        options: _authOptions(token).copyWith(
          sendTimeout: const Duration(seconds: 90),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.skinTypeScanError,
      );
    }
  }

  Future<Map<String, dynamic>> updateSkinAttributes({
    required String token,
    required String skinType,
    required String sensitivityLevel,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/profile/skin-attributes',
        data: {
          'skin_type': skinType,
          'sensitivity_level': sensitivityLevel,
        },
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.skinTypeSaveFailed,
      );
    }
  }

  Future<Map<String, dynamic>> analyzeColorAnalysis({
    required String token,
    required File imageFile,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final formData = FormData.fromMap({
        'language': languageCode,
        'image': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.isNotEmpty
              ? imageFile.uri.pathSegments.last
              : 'face.jpg',
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/color-analysis',
        data: formData,
        options: _authOptions(token).copyWith(
          sendTimeout: const Duration(seconds: 90),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.colorAnalysisError,
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchFaceScanHistory({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<List<dynamic>>(
        '/api/v1/face-scan/history',
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        return const [];
      }
      return data.whereType<Map<String, dynamic>>().toList();
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.faceScanError,
      );
    }
  }

  Future<Map<String, dynamic>> recommendTreatmentCourse({
    required String token,
    required int overallScore,
    required int acneScore,
    required int pigmentationScore,
    required int radianceScore,
    required String summary,
    required List<String> concerns,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/treatment-course/recommend',
        data: {
          'overall_score': overallScore,
          'acne_score': acneScore,
          'pigmentation_score': pigmentationScore,
          'radiance_score': radianceScore,
          'summary': summary,
          'concerns': concerns,
          'language': languageCode,
        },
        options: _authOptions(token).copyWith(
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.treatmentCourseError,
      );
    }
  }

  Future<Map<String, dynamic>> fetchChatStatus({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/chat/status',
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.chatStatusError,
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchChatHistory({
    required String token,
    int limit = 12,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<List<dynamic>>(
        '/api/v1/chat/history',
        queryParameters: {'limit': limit},
        options: _authOptions(token),
      );
      final data = response.data ?? const [];
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.chatHistoryError,
      );
    }
  }

  Future<Map<String, dynamic>> sendChatMessage({
    required String token,
    required String message,
    required String source,
    int? contextId,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final body = <String, dynamic>{
        'message': message,
        'language': languageCode,
        'source': source,
      };
      if (contextId != null) {
        body['context_id'] = contextId;
      }
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/chat/messages',
        data: body,
        options: _authOptions(token),
      );
      final data = response.data;
      if (data == null) {
        throw ApiException(l10n.errorInvalidServerResponse);
      }
      return data;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.chatSendError,
      );
    }
  }

  /// Permanently delete the authenticated account (server purge).
  /// Expects HTTP 204. Wrong password → 403.
  Future<void> deleteAccount({
    required String token,
    required String password,
    required bool confirm,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.delete<void>(
        '/api/v1/account',
        data: {
          'password': password,
          'confirm': confirm,
        },
        options: _authOptions(token),
      );
      final code = response.statusCode ?? 0;
      if (code != 204 && code != 200) {
        throw ApiException(
          l10n.deleteAccountError,
          statusCode: code,
        );
      }
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.deleteAccountError,
      );
    }
  }

  Options _authOptions(String token) {

    return Options(

      headers: {

        'Authorization': 'Bearer $token',

      },

    );

  }



  String _extractErrorMessage(
    DioException error, {
    required AppLocalizations l10n,
    required String fallback,
  }) {
    final responseData = error.response?.data;
    final statusCode = error.response?.statusCode;

    String? serverMessage;

    if (responseData is Map<String, dynamic>) {
      final detail = responseData['detail'];
      if (detail is Map) {
        final code = detail['code']?.toString();
        if (code != null && code.isNotEmpty) {
          serverMessage = code;
        } else if (detail['message'] is String) {
          serverMessage = detail['message'] as String;
        }
      } else if (detail is String && detail.isNotEmpty) {
        serverMessage = detail;
      } else if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] != null) {
          serverMessage = first['msg'].toString();
        }
      }

      serverMessage ??= responseData['message'] is String
          ? responseData['message'] as String
          : null;
    }

    if (serverMessage != null && serverMessage.isNotEmpty) {
      final upper = serverMessage.toUpperCase();
      if (upper.contains('FEATURE_LIMIT_REACHED')) {
        return l10n.featureLimitReached;
      }
      if (upper.contains('FEATURE_LOCKED_UPGRADE_REQUIRED') ||
          upper.contains('FEATURE_')) {
        return l10n.featureLockedUpgradeRequired;
      }
      final mapped = _mapKnownServerMessage(serverMessage, l10n);
      if (mapped != null) {
        return mapped;
      }
      return l10n.localizeServerMessage(
        serverMessage,
        statusCode: statusCode,
      );
    }

    // Scan OCR failures often come back as bare 400s — prefer a clear
    // "retake the photo" hint over a generic unexpected error.
    if (statusCode == 400) {
      return l10n.scanImageUnclear;
    }
    if (statusCode == 413) {
      return l10n.scanImageTooLarge;
    }

    final statusMessage = _statusMessage(l10n, statusCode, error.type);
    if (statusMessage != null) {
      return statusMessage;
    }

    return fallback;
  }

  /// Maps well-known Arabic/English backend detail strings to localized UX
  /// copy, so a language mismatch (Arabic detail + English UI) never collapses
  /// into a useless "unexpected error".
  String? _mapKnownServerMessage(String message, AppLocalizations l10n) {
    final lower = message.toLowerCase();
    if (message.contains('تعذر إيجاد قائمة المكونات') ||
        message.contains('تعذر التعرف على المنتج') ||
        message.contains('ظهر العبوة') ||
        lower.contains('could not find') && lower.contains('ingredient') ||
        lower.contains('could not identify') && lower.contains('product')) {
      return l10n.scanIngredientsNotFound;
    }
    if (message.contains('تعذر قراءة قائمة المكونات') ||
        message.contains('تصويرها بوضوح') ||
        lower.contains('could not read') && lower.contains('ingredient')) {
      return l10n.scanImageUnclear;
    }
    if (message.contains('الصورة المرسلة فارغة') ||
        lower.contains('empty image') ||
        lower.contains('image is empty')) {
      return l10n.scanImageEmpty;
    }
    if (message.contains('حجم الصورة كبير') ||
        (lower.contains('too large') && lower.contains('image')) ||
        (lower.contains('8') &&
            (message.contains('ميجابايت') || lower.contains('mb')))) {
      return l10n.scanImageTooLarge;
    }
    if (message.contains('فشل قراءة المكونات') ||
        message.contains('فشل تحليل المكونات') ||
        lower.contains('failed to analyze') ||
        lower.contains('failed to read')) {
      return l10n.errorAnalyzeProduct;
    }
    return null;
  }

  ApiException _apiExceptionFromDio(
    DioException error, {
    required AppLocalizations l10n,
    required String fallback,
  }) {
    String? featureCode;
    String? requiredTier;
    String? feature;
    final responseData = error.response?.data;
    if (responseData is Map<String, dynamic>) {
      final detail = responseData['detail'];
      if (detail is Map) {
        featureCode = detail['code']?.toString();
        requiredTier = detail['required_tier']?.toString();
        feature = detail['feature']?.toString();
      } else if (detail is String &&
          detail.toUpperCase().contains('FEATURE_')) {
        featureCode = detail;
      }
    }

    return ApiException(
      _extractErrorMessage(error, l10n: l10n, fallback: fallback),
      statusCode: error.response?.statusCode,
      featureCode: featureCode,
      requiredTier: requiredTier,
      feature: feature,
    );
  }

  String? _statusMessage(
    AppLocalizations l10n,
    int? statusCode,
    DioExceptionType type,
  ) {
    if (statusCode == 401) {
      return l10n.sessionExpired;
    }

    if (statusCode == 403) {
      return l10n.featureLockedUpgradeRequired;
    }

    if (statusCode == 404) {
      return l10n.errorNotFoundRoute;
    }

    if (statusCode == 500) {
      return l10n.errorServerInternal;
    }

    if (type == DioExceptionType.connectionTimeout ||
        type == DioExceptionType.receiveTimeout) {
      return l10n.errorConnectionTimeout;
    }

    if (type == DioExceptionType.connectionError) {
      return l10n.errorNoConnection;
    }

    return null;
  }

  // ── Points / rewards (tolerant; 404 => older server) ───────────────

  Future<Map<String, dynamic>> getPointsBalance({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/points/balance',
        options: _authOptions(token),
      );
      return response.data ?? <String, dynamic>{};
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  Future<List<PointsLedgerEvent>> getPointsLedger({
    required String token,
    int limit = 30,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/points/ledger',
        queryParameters: {'limit': limit},
        options: _authOptions(token),
      );
      final events = response.data?['events'];
      if (events is! List) return const [];
      final out = <PointsLedgerEvent>[];
      for (final e in events) {
        if (e is Map<String, dynamic>) {
          out.add(PointsLedgerEvent.fromJson(e));
        } else if (e is Map) {
          out.add(PointsLedgerEvent.fromJson(Map<String, dynamic>.from(e)));
        }
      }
      return out;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  Future<PointsEventResult> postPointsEvent({
    required String token,
    required String eventType,
    required String dayKey,
    required int utcOffsetMinutes,
    required String idempotencyKey,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/points/events',
        data: {
          'event_type': eventType,
          'day_key': dayKey,
          'utc_offset_minutes': utcOffsetMinutes,
          'idempotency_key': idempotencyKey,
        },
        options: _authOptions(token),
      );
      return PointsEventResult.fromJson(response.data ?? <String, dynamic>{});
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  Future<List<RewardItem>> getRewards({
    required String token,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/rewards',
        queryParameters: {'language': languageCode},
        options: _authOptions(token),
      );
      final data = response.data;
      if (data is! List) return const [];
      final out = <RewardItem>[];
      for (final e in data) {
        if (e is Map<String, dynamic>) {
          out.add(RewardItem.fromJson(e));
        } else if (e is Map) {
          out.add(RewardItem.fromJson(Map<String, dynamic>.from(e)));
        }
      }
      return out;
    } on DioException catch (error) {
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }

  /// Expects 409 coming_soon while redemption is disabled.
  Future<void> redeemReward({
    required String token,
    required int rewardId,
    String languageCode = 'ar',
  }) async {
    final l10n = _l10n(languageCode);
    try {
      await _dio.post<dynamic>(
        '/api/v1/rewards/$rewardId/redeem',
        options: _authOptions(token),
      );
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      if (code == 409) {
        throw ApiException(
          'coming_soon',
          statusCode: 409,
          featureCode: 'coming_soon',
        );
      }
      throw _apiExceptionFromDio(
        error,
        l10n: l10n,
        fallback: l10n.errorInvalidServerResponse,
      );
    }
  }
}

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.featureCode,
    this.requiredTier,
    this.feature,
  });

  final String message;
  final int? statusCode;
  final String? featureCode;
  final String? requiredTier;
  final String? feature;

  String get _codeUpper => (featureCode ?? message).toUpperCase();

  bool get isFeatureLimitReached =>
      statusCode == 403 && _codeUpper.contains('FEATURE_LIMIT_REACHED');

  bool get isFeatureTierLocked =>
      statusCode == 403 &&
      _codeUpper.contains('FEATURE_LOCKED_UPGRADE_REQUIRED');

  bool get isFeatureLocked {
    return isFeatureTierLocked || isFeatureLimitReached;
  }

  bool get isRateLimited => statusCode == 429;

  bool get isServerError =>
      statusCode != null && statusCode! >= 500 && statusCode! < 600;

  @override
  String toString() => message;
}



