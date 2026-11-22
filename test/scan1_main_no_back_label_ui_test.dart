import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_failure.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';

void main() {
  test('l10n final / multi / unreadable strings (SCAN-1 MAIN)', () {
    final ar = AppLocalizations(const Locale('ar'));
    final en = AppLocalizations(const Locale('en'));
    expect(ar.scanBackLabelFinalMessage, contains('سجّلناه'));
    expect(en.scanBackLabelFinalMessage.toLowerCase(), contains("can't check"));
    expect(ar.scanMultipleProductsMessage, contains('منتج واحد'));
    expect(en.scanMultipleProductsMessage.toLowerCase(), contains('one product'));
    expect(ar.scanCantReadProductMessage, contains('نقرا'));
    expect(en.scanCantReadProductMessage.toLowerCase(), contains("can't read"));
    // No back-label CTA copy.
    expect(ar.scanPhotographIngredientsCta.toLowerCase(), isNot(contains('مكونات')));
    expect(en.scanPhotographIngredientsCta.toLowerCase(), isNot(contains('ingredient')));
  });

  test('needs_back_label maps immediately to final message (no retake loop)', () {
    final l10n = AppLocalizations(const Locale('en'));
    final provider = ScanProvider();
    provider.debugRegisterBackLabelFailureForTest(l10n);
    expect(provider.failureKind, ScanFailureKind.backLabelExhausted);
    expect(provider.showBackLabelFinalMessage, isTrue);
    expect(provider.errorMessage, l10n.scanBackLabelFinalMessage);
  });

  test('new analyze fields parse null-safe', () {
    final r = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': 'ok',
      'from_cache': false,
    });
    expect(r.needsSingleProduct, isFalse);
    expect(r.retakeHint, isNull);
    expect(r.categoryResolved, isFalse);

    final r2 = ScanAnalysisResult.fromJson({
      'scan_id': 2,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': 'ok',
      'from_cache': false,
      'needs_single_product': true,
      'retake_hint': 'one product',
      'category_resolved': true,
    });
    expect(r2.needsSingleProduct, isTrue);
    expect(r2.retakeHint, 'one product');
    expect(r2.categoryResolved, isTrue);
  });
}
