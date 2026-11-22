import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';

void main() {
  test('fromJson maps identity_only + partial fields', () {
    final identity = ScanAnalysisResult.fromJson({
      'scan_id': 7,
      'compatibility_score': 0.0,
      'safety_score': 0,
      'skin_type_compatibility': false,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'We identified the product.',
      'recommended_alternatives': <dynamic>[],
      'from_cache': false,
      'analysis_source': 'identity_only',
      'confidence': 'none',
      'lookup_notice': 'Photograph the ingredient list.',
      'ingredients_partial': false,
      'found_ingredients': <dynamic>[],
    });
    expect(identity.isIdentityOnly, isTrue);
    expect(identity.hidesScore, isTrue);
    expect(identity.isSafe, isFalse);

    final partial = ScanAnalysisResult.fromJson({
      'scan_id': 8,
      'compatibility_score': 0.0,
      'safety_score': 0,
      'skin_type_compatibility': false,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'incomplete',
      'recommended_alternatives': <dynamic>[],
      'from_cache': false,
      'analysis_source': 'name_lookup',
      'confidence': 'lower',
      'lookup_notice': 'The ingredient list looks incomplete.',
      'ingredients_partial': true,
      'found_ingredients': <dynamic>['Aqua', 'Glycerin', 'Dimethicone'],
    });
    expect(partial.ingredientsPartial, isTrue);
    expect(partial.hidesScore, isTrue);
    expect(partial.foundIngredients, hasLength(3));
  });

  test('l10n identity/partial message avoids safe/آمن', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.scanUnknownProductMessage.toLowerCase(), isNot(contains('safe')));
    expect(en.scanUnknownProductMessage.toLowerCase(), isNot(contains('photograph')));
    expect(ar.scanUnknownProductMessage, isNot(contains('آمن')));
    expect(ar.scanUnknownProductMessage, isNot(contains('صوّري')));
    // SCAN-1 MAIN neutral final copy.
    expect(en.scanUnknownProductMessage, contains("can't check"));
    expect(ar.scanUnknownProductMessage, contains('مش قادرين'));
  });
}
