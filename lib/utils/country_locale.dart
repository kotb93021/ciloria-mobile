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

  /// ISO 3166-1 alpha-2 when possible (EG, SA, AE, …).
  static Future<String> detectCountryCode() async {
    final localeCountry =
        PlatformDispatcher.instance.locale.countryCode?.toUpperCase();
    if (localeCountry != null && localeCountry.length == 2) {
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

    return localeCountry ?? 'US';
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
