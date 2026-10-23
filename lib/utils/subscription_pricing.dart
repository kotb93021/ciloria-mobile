import 'country_locale.dart';

enum PricingRegion {
  egypt,
  saudi,
  uae,
  world,
}

class SubscriptionPricing {
  const SubscriptionPricing({
    required this.region,
    required this.currencyCode,
    required this.currencyLabelAr,
    required this.currencyLabelEn,
    required this.standardMonthly,
    required this.vipMonthly,
    required this.standardOriginalMonthly,
    required this.vipOriginalMonthly,
  });

  final PricingRegion region;
  final String currencyCode;
  final String currencyLabelAr;
  final String currencyLabelEn;
  final double standardMonthly;
  final double vipMonthly;
  final double standardOriginalMonthly;
  final double vipOriginalMonthly;

  // Real annual-commitment discount: paying yearly costs 10 months instead
  // of 12 (~17% off vs. paying the same discounted rate monthly for a
  // year) — this is what makes "Yearly (save more)" an honest claim.
  double get standardYearly => standardMonthly * 10;
  double get vipYearly => vipMonthly * 10;
  // Original (pre-launch-discount) reference price stays a straight ×12 —
  // it's the "what you'd otherwise pay" anchor, not itself discounted for
  // the annual-commitment saving.
  double get standardOriginalYearly => standardOriginalMonthly * 12;
  double get vipOriginalYearly => vipOriginalMonthly * 12;

  /// Backward-compatible alias used by older call sites.
  double get luxuryMonthly => vipMonthly;

  static Future<SubscriptionPricing> resolve() async {
    final country = await CountryLocale.detectCountryCode();
    switch (country) {
      case 'EG':
        return const SubscriptionPricing(
          region: PricingRegion.egypt,
          currencyCode: 'EGP',
          currencyLabelAr: 'جنيه',
          currencyLabelEn: 'EGP',
          standardOriginalMonthly: 199.99,
          standardMonthly: 99.99,
          vipOriginalMonthly: 299.99,
          vipMonthly: 199.99,
        );
      case 'AE':
        return const SubscriptionPricing(
          region: PricingRegion.uae,
          currencyCode: 'AED',
          currencyLabelAr: 'درهم',
          currencyLabelEn: 'AED',
          standardOriginalMonthly: 29.99,
          standardMonthly: 19.99,
          vipOriginalMonthly: 39.99,
          vipMonthly: 29.99,
        );
      case 'SA':
      case 'KW':
      case 'QA':
      case 'OM':
      case 'BH':
        return const SubscriptionPricing(
          region: PricingRegion.saudi,
          currencyCode: 'SAR',
          currencyLabelAr: 'ريال',
          currencyLabelEn: 'SAR',
          standardOriginalMonthly: 29.99,
          standardMonthly: 19.99,
          vipOriginalMonthly: 39.99,
          vipMonthly: 29.99,
        );
      default:
        if (CountryLocale.isArabCountry(country)) {
          return const SubscriptionPricing(
            region: PricingRegion.saudi,
            currencyCode: 'SAR',
            currencyLabelAr: 'ريال',
            currencyLabelEn: 'SAR',
            standardOriginalMonthly: 29.99,
            standardMonthly: 19.99,
            vipOriginalMonthly: 39.99,
            vipMonthly: 29.99,
          );
        }
        return const SubscriptionPricing(
          region: PricingRegion.world,
          currencyCode: 'USD',
          currencyLabelAr: '\$',
          currencyLabelEn: 'USD',
          standardOriginalMonthly: 9.99,
          standardMonthly: 5.99,
          vipOriginalMonthly: 14.99,
          vipMonthly: 8.99,
        );
    }
  }

  String formatAmount(double amount, {required bool isArabic}) {
    final value = amount.toStringAsFixed(2);
    if (currencyCode == 'USD') {
      return '\$$value';
    }
    final currency = isArabic ? currencyLabelAr : currencyLabelEn;
    return isArabic ? '$value $currency' : '$currency $value';
  }

  String standardPrice({required bool yearly, required bool isArabic}) {
    final amount = yearly ? standardYearly : standardMonthly;
    return _withPeriod(formatAmount(amount, isArabic: isArabic), yearly, isArabic);
  }

  String vipPrice({required bool yearly, required bool isArabic}) {
    final amount = yearly ? vipYearly : vipMonthly;
    return _withPeriod(formatAmount(amount, isArabic: isArabic), yearly, isArabic);
  }

  String standardOriginalPrice({required bool yearly, required bool isArabic}) {
    final amount = yearly ? standardOriginalYearly : standardOriginalMonthly;
    return _withPeriod(
      formatAmount(amount, isArabic: isArabic),
      yearly,
      isArabic,
    );
  }

  String vipOriginalPrice({required bool yearly, required bool isArabic}) {
    final amount = yearly ? vipOriginalYearly : vipOriginalMonthly;
    return _withPeriod(
      formatAmount(amount, isArabic: isArabic),
      yearly,
      isArabic,
    );
  }

  /// Alias for older screens.
  String luxuryPrice({required bool yearly, required bool isArabic}) =>
      vipPrice(yearly: yearly, isArabic: isArabic);

  String _withPeriod(String amount, bool yearly, bool isArabic) {
    final period = yearly
        ? (isArabic ? 'سنة' : 'year')
        : (isArabic ? 'شهر' : 'month');
    return '$amount / $period';
  }
}
