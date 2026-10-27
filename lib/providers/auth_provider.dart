import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../utils/country_locale.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _emailKey = 'user_email';
  static const String _fullNameKey = 'user_full_name';
  static const String _countryKey = 'user_country';
  static const String _emailVerifiedKey = 'user_email_verified';

  final ApiService _apiService;

  String? _token;
  String? _userId;
  String? _email;
  String? _fullName;
  String? _countryCode;
  bool _emailVerified = true;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;

  String? get token => _token;
  String? get userId => _userId;
  String? get email => _email;
  String? get fullName => _fullName;
  String? get countryCode => _countryCode;
  bool get emailVerified => _emailVerified;

  /// First name for warm greetings (falls back to email local-part).
  String get displayFirstName {
    final fromName = (_fullName ?? '').trim().split(RegExp(r'\s+')).firstWhere(
          (part) => part.isNotEmpty,
          orElse: () => '',
        );
    if (fromName.isNotEmpty) {
      return fromName;
    }
    final local = (_email ?? '').split('@').first.trim();
    return local;
  }

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    _userId = prefs.getString(_userIdKey);
    _email = prefs.getString(_emailKey);
    _fullName = prefs.getString(_fullNameKey);
    _countryCode = prefs.getString(_countryKey);
    _emailVerified = prefs.getBool(_emailVerifiedKey) ?? true;
    _isInitialized = true;
    notifyListeners();

    // ignore: unawaited_futures
    _detectAndSyncCountry();
    if (isAuthenticated) {
      // ignore: unawaited_futures
      refreshEmailVerificationStatus();
    }
  }

  Future<void> _detectAndSyncCountry() async {
    try {
      final detected = await CountryLocale.detectCountryCode();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_countryKey, detected);
      _countryCode = detected;
      final token = _token;
      if (token != null && token.isNotEmpty) {
        await _apiService.syncUserCountry(
          token: token,
          country: detected,
          source: 'device_region',
        );
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persistEmailVerified(bool value) async {
    _emailVerified = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_emailVerifiedKey, value);
  }

  Future<void> refreshEmailVerificationStatus({
    String languageCode = 'ar',
  }) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      return;
    }
    try {
      final verified = await _apiService.fetchEmailVerified(
        token: token,
        languageCode: languageCode,
      );
      await _persistEmailVerified(verified);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final country = await CountryLocale.detectCountryCode();
      await _apiService.register(
        fullName: fullName,
        email: email,
        password: password,
        languageCode: languageCode,
        country: country,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_countryKey, country);
      await prefs.setString(_fullNameKey, fullName.trim());
      _countryCode = country;
      _fullName = fullName.trim();
      await _persistEmailVerified(false);
    } on ApiException catch (error) {
      _errorMessage = l10n.localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = l10n.errorRegisterFailed;
      _isLoading = false;
      notifyListeners();
      return false;
    }

    _isLoading = false;
    notifyListeners();
    return login(
      email: email,
      password: password,
      languageCode: languageCode,
      forceEmailVerified: false,
    );
  }

  Future<bool> login({
    required String email,
    required String password,
    String languageCode = 'ar',
    bool? forceEmailVerified,
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.login(
        email: email,
        password: password,
        languageCode: languageCode,
      );

      final token = _readToken(response);

      if (token == null || token.isEmpty) {
        throw ApiException(l10n.errorTokenMissing);
      }

      final userId = _readUserId(response) ?? _readUserIdFromToken(token);

      if (userId == null || userId.isEmpty) {
        throw ApiException(l10n.errorUserIdMissing);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userIdKey, userId);
      await prefs.setString(_emailKey, email.trim());

      final fullName = (response['full_name'] ?? response['fullName'] ?? '')
          .toString()
          .trim();
      if (fullName.isNotEmpty) {
        await prefs.setString(_fullNameKey, fullName);
        _fullName = fullName;
      } else {
        _fullName = prefs.getString(_fullNameKey);
      }

      final verified = forceEmailVerified ??
          (response['email_verified'] == true ||
              response['emailVerified'] == true);
      await _persistEmailVerified(verified);

      _token = token;
      _userId = userId;
      _email = email.trim();
      _errorMessage = null;

      final country = await CountryLocale.detectCountryCode();
      await prefs.setString(_countryKey, country);
      _countryCode = country;
      try {
        await _apiService.syncUserCountry(
          token: token,
          country: country,
          source: 'device_region',
          languageCode: languageCode,
        );
      } catch (_) {}
      try {
        await _apiService.syncUserLanguage(
          token: token,
          language: languageCode,
          languageCode: languageCode,
        );
      } catch (_) {}

      return true;
    } on ApiException catch (error) {
      _errorMessage = l10n.localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      return false;
    } catch (_) {
      _errorMessage = l10n.errorUnexpected;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> forgotPassword({
    required String email,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _errorMessage = null;
    try {
      return await _apiService.forgotPassword(
        email: email,
        languageCode: languageCode,
      );
    } on ApiException catch (error) {
      _errorMessage = l10n.localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = l10n.errorUnexpected;
      notifyListeners();
      return null;
    }
  }

  Future<String?> resetPassword({
    required String token,
    required String newPassword,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _errorMessage = null;
    try {
      return await _apiService.resetPassword(
        token: token,
        newPassword: newPassword,
        languageCode: languageCode,
      );
    } on ApiException catch (error) {
      _errorMessage = l10n.localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = l10n.resetPasswordError;
      notifyListeners();
      return null;
    }
  }

  Future<String?> resendVerification({
    required String email,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _errorMessage = null;
    try {
      return await _apiService.resendVerification(
        email: email,
        languageCode: languageCode,
      );
    } on ApiException catch (error) {
      _errorMessage = l10n.localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = l10n.errorUnexpected;
      notifyListeners();
      return null;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_fullNameKey);
    await prefs.remove(_emailVerifiedKey);

    _token = null;
    _userId = null;
    _email = null;
    _fullName = null;
    _emailVerified = true;
    _errorMessage = null;
    notifyListeners();
  }

  /// Call DELETE /api/v1/account then wipe local session state.
  /// Does not clear SharedPreferences by itself — caller should use
  /// [LocalUserData.clearEverything] after success.
  Future<bool> deleteAccount({
    required String password,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    final token = _token;
    if (token == null || token.isEmpty) {
      _errorMessage = l10n.deleteAccountError;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiService.deleteAccount(
        token: token,
        password: password,
        confirm: true,
        languageCode: languageCode,
      );
      _token = null;
      _userId = null;
      _email = null;
      _fullName = null;
      _emailVerified = true;
      _errorMessage = null;
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 403) {
        _errorMessage = l10n.profileDeleteAccountWrongPassword;
      } else {
        _errorMessage = l10n.localizeServerMessage(
          error.message,
          statusCode: error.statusCode,
        );
      }
      return false;
    } catch (_) {
      _errorMessage = l10n.deleteAccountError;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String? _readToken(Map<String, dynamic> response) {
    final directToken = response['token'] ?? response['access_token'];
    if (directToken != null) {
      return directToken.toString();
    }

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final nestedToken = data['token'] ?? data['access_token'];
      if (nestedToken != null) {
        return nestedToken.toString();
      }
    }

    return null;
  }

  String? _readUserId(Map<String, dynamic> response) {
    final directUserId = response['user_id'] ?? response['userId'];
    if (directUserId != null) {
      return directUserId.toString();
    }

    final user = response['user'];
    if (user is Map<String, dynamic>) {
      final nestedId = user['id'] ?? user['_id'];
      if (nestedId != null) {
        return nestedId.toString();
      }
    }

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final nestedUserId = data['user_id'] ?? data['userId'];
      if (nestedUserId != null) {
        return nestedUserId.toString();
      }

      final nestedUser = data['user'];
      if (nestedUser is Map<String, dynamic>) {
        final nestedId = nestedUser['id'] ?? nestedUser['_id'];
        if (nestedId != null) {
          return nestedId.toString();
        }
      }
    }

    return null;
  }

  String? _readUserIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }

      final payload =
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final userId = data['user_id'] ?? data['sub'] ?? data['id'];

      return userId?.toString();
    } catch (_) {
      return null;
    }
  }
}
