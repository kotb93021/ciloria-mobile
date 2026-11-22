import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';

void main() {
  test('fromJson ignores provenance keys (SCAN-1)', () {
    final r = ScanAnalysisResult.fromJson({
      'scan_id': 42,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'Looks suitable.',
      'recommended_alternatives': <dynamic>[],
      'from_cache': false,
      // Legacy / server-internal keys — must not drive UI honesty.
      'ingredients_source': 'web_search',
      'analysis_source': 'ingredients_from_photo',
      'confidence': 'exact',
      'lookup_notice':
          'Ingredients were looked up from the product name, not read from this photo.',
      'from_web': true,
    });
    expect(r.analysisSource, 'ingredients_from_photo');
    expect(r.confidence, 'exact');
    // Client may still parse unknown keys for old APKs, but a web-sourced
    // scored report must not be treated as a special "lookup" UI tier.
    expect(r.safetyScore, 8);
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
      'analysis_source': 'ingredients_from_photo',
      'confidence': 'exact',
      'lookup_notice': 'notice',
    });
    expect(r.scanId, 1);
    expect(r.analysisSource, 'ingredients_from_photo');
  });
}
