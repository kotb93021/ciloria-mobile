import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/country_locale.dart';

class LanguageProvider extends ChangeNotifier {
  LanguageProvider();

  static const _localeKey = 'app_locale_code';

  Locale _locale = localeFromDevice();
  bool _isInitialized = false;
  String _countryCode = 'EG';

  Locale get locale => _locale;
  bool get isInitialized => _isInitialized;
  bool get isArabic => _locale.languageCode == 'ar';
  String get countryCode => _countryCode;
  bool get arabicAllowed => CountryLocale.allowsArabic(_countryCode);
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  /// Maps the phone's system language to Ciloria's supported locales.
  /// Arabic system → Arabic UI; anything else → English.
  static Locale localeFromDevice() {
    final code =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    return code == 'ar' ? const Locale('ar') : const Locale('en');
  }

  Future<void> initialize() async {
    _countryCode = await CountryLocale.detectCountryCode();
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_localeKey);

    if (code == 'en' || code == 'ar') {
      // Explicit choice from login/profile override.
      _locale = Locale(code!);
    } else {
      // First launch (and until the user picks a language): follow the device.
      _locale = localeFromDevice();
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> refreshCountry() async {
    _countryCode = await CountryLocale.detectCountryCode();
    notifyListeners();
  }

  Future<void> setLocale(Locale locale, {bool forcePersist = false}) async {
    if (_locale == locale && !forcePersist) {
      return;
    }
    _locale = locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
  }

  Future<void> setArabic() => setLocale(const Locale('ar'));

  Future<void> setEnglish() => setLocale(const Locale('en'));
}
