import '../l10n/app_localizations.dart';

/// PROMPT 41B — Brand + ProductName titles; never ingredient text.
class ScanProductTitle {
  ScanProductTitle._();

  static String displayName({
    required AppLocalizations l10n,
    String? brand,
    String? productName,
    String? customDisplayName,
    String? category,
    String ingredientsText = '',
  }) {
    final custom = (customDisplayName ?? '').trim();
    if (custom.isNotEmpty) return custom;

    var b = (brand ?? '').trim();
    var n = (productName ?? '').trim();
    if (b.isEmpty && n.isEmpty) {
      final parsed = parseBrandAndName(ingredientsText);
      b = parsed.$1;
      n = parsed.$2;
    }
    if (b.isNotEmpty && n.isNotEmpty) return '$b $n';
    if (n.isNotEmpty) return n;
    if (b.isNotEmpty) return b;
    return l10n.unnamedProductCategory(category ?? 'unknown');
  }

  static (String, String) parseBrandAndName(String ingredientsText) {
    var brand = '';
    var name = '';
    for (final line in ingredientsText.split('\n')) {
      final upper = line.toUpperCase();
      if (upper.startsWith('PRODUCT:')) {
        name = line.split(':').skip(1).join(':').trim();
      } else if (upper.startsWith('BRAND:')) {
        brand = line.split(':').skip(1).join(':').trim();
      }
    }
    return (brand, name);
  }

  static String resolveCategory({
    String? category,
    String brand = '',
    String productName = '',
    String ingredientsText = '',
  }) {
    final raw = (category ?? '').trim().toLowerCase().replaceAll(' ', '_');
    const canonical = {
      'cleansers_removers',
      'toners_mists',
      'serums_treatments',
      'exfoliators',
      'moisturizers_barrier',
      'sun_care',
      'eye_care',
      'masks_extras',
    };
    const legacyToCanonical = {
      'cleanser': 'cleansers_removers',
      'toner': 'toners_mists',
      'treatment': 'serums_treatments',
      'serum': 'serums_treatments',
      'moisturizer': 'moisturizers_barrier',
      'sunscreen': 'sun_care',
      'exfoliant': 'exfoliators',
      'mask': 'masks_extras',
      'eye_care': 'eye_care',
    };
    if (canonical.contains(raw)) return raw;
    if (legacyToCanonical.containsKey(raw)) return legacyToCanonical[raw]!;
    final blob = '$brand $productName $ingredientsText'.toLowerCase();
    if (blob.contains('sunscreen') ||
        blob.contains('spf') ||
        blob.contains('واقي شمس')) {
      return 'sun_care';
    }
    if (blob.contains('cleanser') ||
        blob.contains('غسول') ||
        blob.contains('face wash')) {
      return 'cleansers_removers';
    }
    if (blob.contains('moisturizer') || blob.contains('مرطب')) {
      return 'moisturizers_barrier';
    }
    if (blob.contains('toner') || blob.contains('تونر')) return 'toners_mists';
    if (blob.contains('serum') || blob.contains('سيروم')) {
      return 'serums_treatments';
    }
    if (blob.contains('mask') || blob.contains('ماسك')) return 'masks_extras';
    if (blob.contains('exfoliant') || blob.contains('مقشر')) {
      return 'exfoliators';
    }
    if (blob.contains('eye cream') || blob.contains('كريم عين')) {
      return 'eye_care';
    }
    return 'unknown';
  }
}
