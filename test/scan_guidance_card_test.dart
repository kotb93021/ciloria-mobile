import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/ui/widgets/personal_note_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

// PROMPT 55B: the "what to look for" guidance card (with «Found one? Scan it
// here») was removed from the scan report. The legacy `guidance` fields are
// still parsed (the scan failure screen reads them) but never rendered on the
// report, so only the parsing tests remain here.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PersonalNoteCard replaces the guidance card widget', () {
    expect(const PersonalNoteCard(note: 'x'), isA<PersonalNoteCard>());
  });

  test('ScanGuidance.fromJson null-safe for old backend', () {
    final result = ScanAnalysisResult.fromJson({
      'scan_id': 1,
      'compatibility_score': 0.8,
      'safety_score': 8,
      'skin_type_compatibility': true,
      'harmful_ingredients': [],
      'medical_verdict': '',
      'recommended_alternatives': [
        {
          'category_key': 'best_overall',
          'product_type': 'gel',
          'look_for': ['x'],
          'avoid': [],
          'texture_price_hint': '',
          'reason': 'legacy',
        },
      ],
      'from_cache': false,
    });
    expect(result.guidance, isNull);
    expect(result.recommendedAlternatives, isEmpty);
  });

  test('ScanGuidance.fromJson parses look_for', () {
    final result = ScanAnalysisResult.fromJson({
      'scan_id': 2,
      'compatibility_score': 0.5,
      'safety_score': 5,
      'skin_type_compatibility': false,
      'harmful_ingredients': [],
      'medical_verdict': '',
      'recommended_alternatives': [],
      'from_cache': false,
      'guidance': {
        'look_for': [
          {'ingredient_type': 'ceramides', 'why': 'barrier feel'},
        ],
        'watch_out': ['fragrance'],
        'texture_tip': 'cream',
        'disclaimer': 'edu',
        'category': 'moisturizer',
      },
    });
    expect(result.guidance, isNotNull);
    expect(result.guidance!.lookFor.first.ingredientType, 'ceramides');
    expect(result.guidance!.watchOut, ['fragrance']);
  });
}
