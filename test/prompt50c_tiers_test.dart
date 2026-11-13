import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';

Map<String, dynamic> _base({
  required String analysisSource,
  String verification = 'verified',
  bool partial = false,
  List<String> found = const [],
  int safety = 0,
}) {
  return {
    'scan_id': 1,
    'compatibility_score': safety / 10.0,
    'safety_score': safety,
    'skin_type_compatibility': safety >= 7,
    'harmful_ingredients': <dynamic>[],
    'medical_verdict': 'note',
    'recommended_alternatives': <dynamic>[],
    'from_cache': false,
    'analysis_source': analysisSource,
    'confidence': analysisSource == 'identity_only' ? 'none' : 'lower',
    'lookup_notice': 'notice',
    'ingredients_partial': partial,
    'found_ingredients': found,
    'verification': verification,
    'grounding_host': verification == 'verified' && analysisSource == 'name_lookup'
        ? 'sephora.com'
        : '',
  };
}

void main() {
  test('identity_only hides score', () {
    final r = ScanAnalysisResult.fromJson(
      _base(analysisSource: 'identity_only', verification: 'unverified'),
    );
    expect(r.isIdentityOnly, isTrue);
    expect(r.hidesScore, isTrue);
    expect(r.isSafe, isFalse);
  });

  test('partial hides score', () {
    final r = ScanAnalysisResult.fromJson(
      _base(
        analysisSource: 'name_lookup',
        partial: true,
        found: const ['Aqua', 'Glycerin'],
      ),
    );
    expect(r.ingredientsPartial, isTrue);
    expect(r.hidesScore, isTrue);
  });

  test('unverified hides score and is labeled', () {
    final r = ScanAnalysisResult.fromJson(
      _base(
        analysisSource: 'name_lookup',
        verification: 'unverified',
        found: const ['Aqua', 'Glycerin', 'Dimethicone'],
      ),
    );
    expect(r.isUnverified, isTrue);
    expect(r.hidesScore, isTrue);
    expect(r.foundIngredients, hasLength(3));
  });

  test('verified photo score remains visible', () {
    final r = ScanAnalysisResult.fromJson(
      _base(
        analysisSource: 'ingredients_from_photo',
        verification: 'verified',
        safety: 8,
        found: const ['Aqua', 'Glycerin', 'Niacinamide'],
      ),
    );
    expect(r.hidesScore, isFalse);
    expect(r.isSafe, isTrue);
  });

  test('l10n unverified copy avoids safe/آمن', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.scanUnknownProductMessage.toLowerCase(), isNot(contains('safe')));
    expect(en.scanSensitivityFullResultCta.toLowerCase(),
        isNot(contains('safe')));
    expect(ar.scanUnknownProductMessage, isNot(contains('آمن')));
    expect(ar.scanSensitivityFullResultCta, isNot(contains('آمن')));
  });
}
