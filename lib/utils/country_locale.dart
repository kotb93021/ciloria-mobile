import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_timezone/flutter_timezone.dart';

/// Device country detection for pricing + Ciloria tone of voice.
class CountryLocale {
  CountryLocale._();

  static const arabCountries = {
    'EG',
    'SA',
    'AE',
    'KW',
    'QA',
    'OM',
    'BH',
    'IQ',
    'JO',
    'LB',
    'SY',
    'PS',
    'YE',
    'SD',
    'LY',
    'TN',
    'DZ',
    'MA',
    'MR',
  };

  /// Null-safe ISO 3166-1 alpha-2 from a raw locale country string.
  /// Returns null when missing/invalid (caller may fall back).
  static String? normalizeCountryCode(String? raw) {
    final code = raw?.trim().toUpperCase();
    if (code == null || code.length != 2) {
      return null;
    }
    final a = code.codeUnitAt(0);
    final b = code.codeUnitAt(1);
    final isLetter = (int u) => (u >= 65 && u <= 90);
    if (!isLetter(a) || !isLetter(b)) {
      return null;
    }
    return code;
  }

  /// Device region only (no GPS, no reverse-geocode). Null when unavailable.
  static String? deviceRegionCountryCode() {
    return normalizeCountryCode(
      PlatformDispatcher.instance.locale.countryCode,
    );
  }

  /// ISO 3166-1 alpha-2 when possible (EG, SA, AE, …).
  ///
  /// Priority for auto-detect (no new permissions):
  /// 1) weather location country — not available today (weather uses a
  ///    pre-mapped capital for an already-known country code; no GPS).
  /// 2) device region ([PlatformDispatcher.locale.countryCode])
  /// 3) coarse timezone heuristic, then 'US'
  static Future<String> detectCountryCode() async {
    final localeCountry = deviceRegionCountryCode();
    if (localeCountry != null) {
      return localeCountry;
    }

    try {
      final tz = await FlutterTimezone.getLocalTimezone();
      final id = tz.identifier.toLowerCase();
      if (id.contains('cairo') || id.contains('egypt')) {
        return 'EG';
      }
      if (id.contains('riyadh') ||
          id.contains('jeddah') ||
          id.contains('saudi')) {
        return 'SA';
      }
      if (id.contains('dubai') || id.contains('abu_dhabi')) {
        return 'AE';
      }
      if (id.contains('kuwait')) {
        return 'KW';
      }
      if (id.contains('qatar') || id.contains('doha')) {
        return 'QA';
      }
      if (id.contains('muscat') || id.contains('oman')) {
        return 'OM';
      }
      if (id.contains('bahrain')) {
        return 'BH';
      }
    } catch (_) {}

    return 'US';
  }

  static bool isEgyptian(String? countryCode) =>
      (countryCode ?? '').trim().toUpperCase() == 'EG';

  static bool isArabCountry(String? countryCode) {
    final code = (countryCode ?? '').trim().toUpperCase();
    return arabCountries.contains(code);
  }

  /// Arabic UI is available worldwide (user choice).
  static bool allowsArabic(String? countryCode) => true;

  /// Curated countries offered in the Profile "country" picker, so users can
  /// self-correct Ciloria's tone-of-voice/dialect and regional pricing when
  /// device-locale auto-detection guesses wrong (e.g. an Egyptian user whose
  /// phone system region is set to the US). The last entry is a catch-all
  /// for everyone else in the world.
  static const selectableCountries = [
    SelectableCountry('EG', 'مصر', 'Egypt'),
    SelectableCountry('SA', 'السعودية', 'Saudi Arabia'),
    SelectableCountry('AE', 'الإمارات', 'United Arab Emirates'),
    SelectableCountry('KW', 'الكويت', 'Kuwait'),
    SelectableCountry('QA', 'قطر', 'Qatar'),
    SelectableCountry('OM', 'عُمان', 'Oman'),
    SelectableCountry('BH', 'البحرين', 'Bahrain'),
    SelectableCountry('JO', 'الأردن', 'Jordan'),
    SelectableCountry('IQ', 'العراق', 'Iraq'),
    SelectableCountry('LB', 'لبنان', 'Lebanon'),
    SelectableCountry('SY', 'سوريا', 'Syria'),
    SelectableCountry('PS', 'فلسطين', 'Palestine'),
    SelectableCountry('YE', 'اليمن', 'Yemen'),
    SelectableCountry('SD', 'السودان', 'Sudan'),
    SelectableCountry('LY', 'ليبيا', 'Libya'),
    SelectableCountry('TN', 'تونس', 'Tunisia'),
    SelectableCountry('DZ', 'الجزائر', 'Algeria'),
    SelectableCountry('MA', 'المغرب', 'Morocco'),
    SelectableCountry('MR', 'موريتانيا', 'Mauritania'),
    SelectableCountry('OTHER', 'دولة أخرى', 'Other country'),
  ];

  /// Resolves a picker choice to a real, backend-storable 2-letter code.
  /// "OTHER" has no single real code, so fall back to device detection when
  /// it yields a non-Arab country, otherwise a neutral international code.
  static Future<String> resolveSelection(String pickedCode) async {
    if (pickedCode != 'OTHER') {
      return pickedCode;
    }
    final detected = await detectCountryCode();
    if (!isArabCountry(detected)) {
      return detected;
    }
    return 'US';
  }
}

class SelectableCountry {
  const SelectableCountry(this.code, this.nameAr, this.nameEn);

  final String code;
  final String nameAr;
  final String nameEn;

  String label(bool isArabic) => isArabic ? nameAr : nameEn;
}
