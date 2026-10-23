import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/utils/country_locale.dart';

void main() {
  group('CountryLocale.normalizeCountryCode', () {
    test('accepts valid ISO alpha-2', () {
      expect(CountryLocale.normalizeCountryCode('eg'), 'EG');
      expect(CountryLocale.normalizeCountryCode(' SA '), 'SA');
      expect(CountryLocale.normalizeCountryCode('AE'), 'AE');
    });

    test('null-safe rejects invalid or missing', () {
      expect(CountryLocale.normalizeCountryCode(null), isNull);
      expect(CountryLocale.normalizeCountryCode(''), isNull);
      expect(CountryLocale.normalizeCountryCode('E'), isNull);
      expect(CountryLocale.normalizeCountryCode('EGY'), isNull);
      expect(CountryLocale.normalizeCountryCode('12'), isNull);
      expect(CountryLocale.normalizeCountryCode('E1'), isNull);
    });
  });

  test('deviceRegionCountryCode is null-safe (no throw)', () {
    // May be null in test environments without a region; must not throw.
    final code = CountryLocale.deviceRegionCountryCode();
    if (code != null) {
      expect(code.length, 2);
      expect(CountryLocale.normalizeCountryCode(code), code);
    }
  });
}
