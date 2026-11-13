/// PROMPT 54 — care course product readiness (client-side, deterministic).
library;

import '../models/care_course.dart';
import '../models/scan_history_item.dart';
import 'routine_builder_catalog.dart';

/// Categories every course needs on top of its own focus categories.
const List<String> kCareCourseCoreCategories = [
  'cleansers_removers',
  'moisturizers_barrier',
  'sun_care',
];

class CareCourseReadiness {
  const CareCourseReadiness({
    required this.required,
    required this.covered,
  });

  /// Required categories in display order.
  final List<String> required;

  /// Required categories that have at least one passed-check product.
  final Set<String> covered;

  List<String> get missing =>
      [for (final c in required) if (!covered.contains(c)) c];

  int get percent => readinessPercent(covered.length, required.length);

  bool get isComplete => required.isNotEmpty && missing.isEmpty;
}

/// covered / required as a whole percent, rounded half up; 0 when nothing is required.
int readinessPercent(int covered, int required) {
  if (required <= 0) return 0;
  final c = covered.clamp(0, required);
  return ((c * 100) / required).round();
}

/// Course focus categories first, then the core categories, without duplicates.
List<String> careCourseRequiredCategories(CareCourse course) {
  final out = <String>[];
  for (final area in course.focusAreas) {
    final cat = toCanonicalRoutineCategory(area.category);
    if (kRoutineBuilderCategoryKeys.contains(cat) && !out.contains(cat)) {
      out.add(cat);
    }
  }
  for (final cat in kCareCourseCoreCategories) {
    if (!out.contains(cat)) out.add(cat);
  }
  return out;
}

CareCourseReadiness computeCareCourseReadiness(
  CareCourse course,
  Iterable<ScanHistoryItem> history,
) {
  final required = careCourseRequiredCategories(course);
  final covered = <String>{};
  for (final item in history) {
    if (!item.isSafe) continue;
    final cat = toCanonicalRoutineCategory(item.resolvedCategory());
    if (required.contains(cat)) covered.add(cat);
  }
  return CareCourseReadiness(required: required, covered: covered);
}
