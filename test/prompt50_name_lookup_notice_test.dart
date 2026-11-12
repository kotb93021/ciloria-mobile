import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';

void main() {
  test('fromJson maps PROMPT 50 honesty fields', () {
    final r = ScanAnalysisResult.fromJson({
      'scan_id': 42,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'Looks suitable.',
      'recommended_alternatives': <dynamic>[],
      'from_cache': false,
      'ingredients_source': 'web_search',
      'analysis_source': 'name_lookup',
      'confidence': 'lower',
      'lookup_notice':
          'Ingredients were looked up from the product name, not read from this photo.',
    });
    expect(r.analysisSource, 'name_lookup');
    expect(r.confidence, 'lower');
    expect(r.ingredientsFromLookup, isTrue);
    expect(r.lookupNotice, contains('product name'));
    expect(r.lookupNotice.toLowerCase(), isNot(contains('safe')));
  });

  test('old clients ignore unknown honesty fields without crashing', () {
    final r = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.7,
      'safety_score': 7,
      'skin_type_compatibility': true,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'ok',
      'recommended_alternatives': <dynamic>[],
      'from_cache': false,
      'totally_unknown_field': {'x': 1},
      'analysis_source': 'name_lookup',
      'confidence': 'lower',
      'lookup_notice': 'notice',
    });
    expect(r.scanId, 1);
    expect(r.ingredientsFromLookup, isTrue);
  });

  test('l10n name-lookup copy avoids safe/آمن and points to INCI rescan', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.scanIngredientsSourceNote(''), contains('product name'));
    expect(en.scanIngredientsSourceNote('').toLowerCase(), isNot(contains('safe')));
    expect(en.scanNameLookupExactCta.toLowerCase(), contains('ingredient list'));
    expect(ar.scanIngredientsSourceNote(''), contains('اسم المنتج'));
    expect(ar.scanIngredientsSourceNote(''), isNot(contains('آمن')));
    expect(ar.scanNameLookupExactCta, contains('المكونات'));
  });
}
