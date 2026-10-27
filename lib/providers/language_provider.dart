import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_languages.dart';
import '../utils/country_locale.dart';

class LanguageProvider extends ChangeNotifier {
  LanguageProvider();

  static const _localeKey = 'app_locale_code';
  static const _languageChosenKey = 'language_chosen';

  Locale _locale = fallbackAppLanguage.locale;
  bool _isInitialized = false;
  bool _languageChosen = false;
  String _countryCode = 'EG';

  Locale get locale => _locale;
  bool get isInitialized => _isInitialized;
  bool get languageChosen => _languageChosen;
  bool get isArabic => _locale.languageCode == 'ar';
  String get countryCode => _countryCode;
  bool get arabicAllowed => CountryLocale.allowsArabic(_countryCode);

  AppLanguage get currentLanguage =>
      appLanguageByCode(_locale.languageCode) ?? fallbackAppLanguage;

  TextDirection get textDirection => currentLanguage.isAvailable
      ? currentLanguage.textDirection
      : (_locale.languageCode == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr);

  /// Device language + region → available AppLanguage (ar for Arabic countries).
  static Locale localeFromDevice({String? countryCode}) {
    final device = PlatformDispatcher.instance.locale;
    return preselectAppLanguage(
      device.languageCode,
      deviceCountryCode: countryCode ?? device.countryCode,
    ).locale;
  }

  Future<void> initialize() async {
    _countryCode = await CountryLocale.detectCountryCode();
    final prefs = await SharedPreferences.getInstance();
    final chosen = prefs.getBool(_languageChosenKey) ?? false;
    final code = prefs.getString(_localeKey);

    // Migration: users who already persisted ar/en never see first-launch.
    if (chosen || code == 'en' || code == 'ar') {
      _languageChosen = true;
      if (!chosen && (code == 'en' || code == 'ar')) {
        await prefs.setBool(_languageChosenKey, true);
      }
      final lang = appLanguageByCode(code);
      if (lang != null && lang.isAvailable) {
        _locale = lang.locale;
      } else {
        _locale = localeFromDevice(countryCode: _countryCode);
      }
    } else {
      _languageChosen = false;
      _locale = localeFromDevice(countryCode: _countryCode);
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> refreshCountry() async {
    _countryCode = await CountryLocale.detectCountryCode();
    notifyListeners();
  }

  Future<void> setLocale(Locale locale, {bool forcePersist = false}) async {
    final lang = appLanguageByCode(locale.languageCode);
    if (lang == null || !lang.isAvailable) {
      return;
    }
    if (_locale == lang.locale && !forcePersist) {
      return;
    }
    _locale = lang.locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, lang.code);
  }

  Future<void> setAppLanguage(AppLanguage language) async {
    if (!language.isAvailable) {
      return;
    }
    await setLocale(language.locale, forcePersist: true);
  }

  /// Persist choice and mark first-launch picker complete.
  Future<void> completeLanguageChoice(AppLanguage language) async {
    if (!language.isAvailable) {
      return;
    }
    await setLocale(language.locale, forcePersist: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_languageChosenKey, true);
    _languageChosen = true;
    notifyListeners();
  }

  Future<void> setArabic() => setLocale(const Locale('ar'));

  Future<void> setEnglish() => setLocale(const Locale('en'));
}
