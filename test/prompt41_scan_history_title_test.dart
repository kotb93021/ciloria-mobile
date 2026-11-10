// PROMPT 41B — history titles are Brand+Name or Unnamed <category>, never INCI.
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/utils/scan_product_title.dart';
import 'package:flutter/material.dart';

void main() {
  final en = AppLocalizations(const Locale('en'));
  final ar = AppLocalizations(const Locale('ar'));

  test('brand + name title', () {
    expect(
      ScanProductTitle.displayName(
        l10n: en,
        brand: 'CeraVe',
        productName: 'Hydrating Cleanser',
        category: 'cleanser',
      ),
      'CeraVe Hydrating Cleanser',
    );
  });

  test('unnamed category fallback en/ar', () {
    expect(en.unnamedProductCategory('cleanser'), 'Unnamed cleanser');
    expect(ar.unnamedProductCategory('cleanser'), contains('غسول'));
    expect(ar.unnamedProductCategory('cleanser'), contains('بدون اسم'));
  });

  test('old row never uses ingredient as title', () {
    final item = ScanHistoryItem.fromJson({
      'scan_id': 1,
      'ingredients_text': 'Niacinamide, Aqua, Glycerin',
      'skin_type': 'oily',
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': 'ok',
      'scan_date': '2026-11-10T10:00:00Z',
      'product_category': 'moisturizer',
      'category': 'moisturizer',
    });
    final title = item.titleFor(en);
    expect(title, 'Unnamed moisturizer');
    expect(title.contains('Niacinamide'), isFalse);
  });

  test('old row PRODUCT/BRAND headers', () {
    final item = ScanHistoryItem.fromJson({
      'scan_id': 2,
      'ingredients_text': 'PRODUCT: Soft Cream\nBRAND: La Roche\nAqua',
      'skin_type': 'dry',
      'compatibility_score': 0.9,
      'safety_score': 9,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': 'ok',
      'scan_date': '2026-11-10T10:00:00Z',
    });
    expect(item.titleFor(en), 'La Roche Soft Cream');
  });

  test('category chip labels localized', () {
    expect(en.scanCategoryChipLabel('sunscreen'), 'Sunscreen');
    expect(ar.scanCategoryChipLabel('sunscreen'), 'واقي شمس');
  });
}
