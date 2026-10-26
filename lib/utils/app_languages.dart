import 'package:flutter/material.dart';

/// When true, unavailable registry entries appear disabled with "Coming soon".
const bool showComingSoonLanguages = true;

/// Single editable catalog of app languages.
///
/// [isAvailable] must stay false until UI strings are complete **and** backend
/// AI/notifications can emit that language (today: Arabic + English only).
@immutable
class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.textDirection,
    required this.isAvailable,
    this.continueLabel,
  });

  final String code;
  final String nativeName;
  final String englishName;
  final TextDirection textDirection;
  final bool isAvailable;

  /// Continue CTA on the first-launch picker (available languages only).
  final String? continueLabel;

  Locale get locale => Locale(code);
}

/// Ordered registry — edit availability / names here only.
const List<AppLanguage> kAppLanguages = [
  AppLanguage(
    code: 'ar',
    nativeName: 'العربية',
    englishName: 'Arabic',
    textDirection: TextDirection.rtl,
    isAvailable: true,
    continueLabel: 'استمري',
  ),
  AppLanguage(
    code: 'en',
    nativeName: 'English',
    englishName: 'English',
    textDirection: TextDirection.ltr,
    isAvailable: true,
    continueLabel: 'Continue',
  ),
  AppLanguage(
    code: 'fr',
    nativeName: 'Français',
    englishName: 'French',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'es',
    nativeName: 'Español',
    englishName: 'Spanish',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'de',
    nativeName: 'Deutsch',
    englishName: 'German',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'pt',
    nativeName: 'Português',
    englishName: 'Portuguese',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'tr',
    nativeName: 'Türkçe',
    englishName: 'Turkish',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'it',
    nativeName: 'Italiano',
    englishName: 'Italian',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'ru',
    nativeName: 'Русский',
    englishName: 'Russian',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
  AppLanguage(
    code: 'id',
    nativeName: 'Bahasa Indonesia',
    englishName: 'Indonesian',
    textDirection: TextDirection.ltr,
    isAvailable: false,
  ),
];

List<AppLanguage> get availableAppLanguages =>
    kAppLanguages.where((l) => l.isAvailable).toList(growable: false);

List<Locale> get supportedAppLocales =>
    availableAppLanguages.map((l) => l.locale).toList(growable: false);

AppLanguage? appLanguageByCode(String? code) {
  if (code == null || code.isEmpty) {
    return null;
  }
  final lower = code.toLowerCase();
  for (final lang in kAppLanguages) {
    if (lang.code == lower) {
      return lang;
    }
  }
  return null;
}

AppLanguage get fallbackAppLanguage =>
    appLanguageByCode('en') ?? kAppLanguages[1];

/// Device [languageCode] → available language, else English.
AppLanguage preselectAppLanguage(String? deviceLanguageCode) {
  final match = appLanguageByCode(deviceLanguageCode);
  if (match != null && match.isAvailable) {
    return match;
  }
  return fallbackAppLanguage;
}
