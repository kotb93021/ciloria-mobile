import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

// PROMPT 55B: the on-report guidance card was replaced by the personal-note
// card, so only the parsing / generic-fallback model tests remain here (the
// failure screen still uses `ScanGuidance.generic`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('generic guidance has content in ar and en', () {
    final ar = ScanGuidance.generic(AppLocalizations(const Locale('ar')));
    final en = ScanGuidance.generic(AppLocalizations(const Locale('en')));
    expect(ar.hasContent, isTrue);
    expect(en.hasContent, isTrue);
    expect(en.lookFor.first.ingredientType, isNotEmpty);
  });

  test('fromJson with empty guidance object yields null hasContent path', () {
    final parsed = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.5,
      'safety_score': 5,
      'skin_type_compatibility': true,
      'harmful_ingredients': <dynamic>[],
      'medical_verdict': 'ok',
      'recommended_alternatives': <dynamic>[],
      'guidance': <String, dynamic>{},
      'from_cache': false,
    });
    expect(parsed.guidance, isNull);
    final filled = parsed.withGuidance(
      ScanGuidance.generic(AppLocalizations(const Locale('en'))),
    );
    expect(filled.guidance!.hasContent, isTrue);
  });
}
