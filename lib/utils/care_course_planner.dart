import '../models/care_course.dart';
import '../models/face_scan_result.dart';

/// Deterministic local planner for face-scan care courses (PROMPT 43B).
///
/// 43A server planner may replace this later; mobile stays self-sufficient.
class CareCoursePlanner {
  const CareCoursePlanner._();

  static CareCourseCtaMode ctaModeForScore(int overallScore) {
    if (overallScore < 9) return CareCourseCtaMode.careOnly;
    return CareCourseCtaMode.chooseImproveOrMaintain;
  }

  static int durationWeeksFor(CareCourseKind kind) {
    switch (kind) {
      case CareCourseKind.care:
        return 4;
      case CareCourseKind.improvement:
        return 3;
      case CareCourseKind.maintenance:
        return 2;
    }
  }

  static CareCoursePlan plan(
    FaceScanResult scan,
    CareCourseKind kind, {
    required String languageCode,
  }) {
    final ar = languageCode.toLowerCase().startsWith('ar');
    final weeks = durationWeeksFor(kind);
    final focus = _focusAreas(scan, ar: ar);
    final goals = focus.map((f) => f.category).toList();
    return CareCoursePlan(
      kind: kind,
      title: _title(kind, ar: ar),
      durationWeeks: weeks,
      focusAreas: focus,
      weeklyOutline: _weeklyOutline(kind, weeks, goals, ar: ar),
      disclaimer: ar
          ? 'كورس عناية عام من سيلوريا — إرشاد لطيف للعناية اليومية، مش بديل عن استشارة متخصصة.'
          : 'A general Ciloria care course — gentle everyday guidance, not a substitute for specialist advice.',
      goalLabels: goals,
      faceScanId: scan.faceScanId,
      baselineOverall: scan.overallScore,
    );
  }

  static String _title(CareCourseKind kind, {required bool ar}) {
    switch (kind) {
      case CareCourseKind.care:
        return ar ? 'كورس عناية' : 'Care course';
      case CareCourseKind.improvement:
        return ar ? 'كورس تحسين' : 'Improvement course';
      case CareCourseKind.maintenance:
        return ar ? 'كورس الحفاظ' : 'Maintenance course';
    }
  }

  static List<CareCourseFocusArea> _focusAreas(
    FaceScanResult scan, {
    required bool ar,
  }) {
    final ranked = <_ScoreBucket>[
      _ScoreBucket('acne', scan.acneScore),
      _ScoreBucket('pigmentation', scan.pigmentationScore),
      _ScoreBucket('radiance', scan.radianceScore),
    ]..sort((a, b) => a.score.compareTo(b.score));

    final picked = <String>{};
    for (final bucket in ranked.take(2)) {
      picked.add(bucket.key);
    }
    for (final raw in scan.concerns) {
      final key = _normalizeConcern(raw);
      if (key != null) picked.add(key);
      if (picked.length >= 3) break;
    }
    if (picked.isEmpty) {
      picked.add('radiance');
    }

    return picked.map((key) => _areaFor(key, ar: ar)).toList();
  }

  static String? _normalizeConcern(String raw) {
    final t = raw.toLowerCase().trim();
    if (t.contains('acne') || t.contains('حبوب') || t.contains('بثور')) {
      return 'acne';
    }
    if (t.contains('pigment') ||
        t.contains('dark') ||
        t.contains('بقع') ||
        t.contains('تصبغ')) {
      return 'pigmentation';
    }
    if (t.contains('dull') ||
        t.contains('radiance') ||
        t.contains('glow') ||
        t.contains('بهتان') ||
        t.contains('إشراق')) {
      return 'radiance';
    }
    if (t.contains('hydrat') || t.contains('dry') || t.contains('جفاف')) {
      return 'hydration';
    }
    return null;
  }

  static CareCourseFocusArea _areaFor(String key, {required bool ar}) {
    switch (key) {
      case 'acne':
        return CareCourseFocusArea(
          category: ar ? 'صفاوة المسام' : 'Clearer look',
          why: ar
              ? 'درجة الحبوب في المسح كانت الأضعف، فالكورس بيركّز على روتين لطيف يومي.'
              : 'Your scan’s clearer-look score was the softer area, so we keep the routine gentle and steady.',
          lookFor: ar
              ? 'راقبي الإحساس بالراحة بعد الغسول وتقليل اللمعان الزائد.'
              : 'Notice comfort after cleansing and less midday shine.',
        );
      case 'pigmentation':
        return CareCourseFocusArea(
          category: ar ? 'توحيد اللون' : 'Even tone',
          why: ar
              ? 'درجة التصبغ محتاجة متابعة هادية مع حماية يومية.'
              : 'Tone evenness needs calm consistency plus daily protection.',
          lookFor: ar
              ? 'راقبي نعومة التباين في المناطق اللي بتطلع أكتر في الضوء.'
              : 'Watch softer contrast in areas that catch the light most.',
        );
      case 'hydration':
        return CareCourseFocusArea(
          category: ar ? 'ترطيب ثابت' : 'Steady hydration',
          why: ar
              ? 'الجفاف بيأثّر على ملمس البشرة، فالكورس بيثبّت الترطيب.'
              : 'Dryness affects texture feel, so the course locks in moisture.',
          lookFor: ar
              ? 'راقبي الليونة الصباحية وقلة الشدّ بعد الغسيل.'
              : 'Notice morning softness and less tight feel after washing.',
        );
      case 'radiance':
      default:
        return CareCourseFocusArea(
          category: ar ? 'إشراق لطيف' : 'Soft glow',
          why: ar
              ? 'درجة الإشراق كانت محتاجة دعم بسيط عبر روتين منتظم.'
              : 'Glow scored softer, so we support it with a steady weekly rhythm.',
          lookFor: ar
              ? 'راقبي بريق خفيف متساوٍ من غير إحساس ثقيل.'
              : 'Look for an even soft glow without a heavy feel.',
        );
    }
  }

  static List<CareCourseWeekOutline> _weeklyOutline(
    CareCourseKind kind,
    int weeks,
    List<String> goals, {
    required bool ar,
  }) {
    final focusHint = goals.isEmpty ? (ar ? 'العناية' : 'care') : goals.first;
    final out = <CareCourseWeekOutline>[];
    for (var w = 1; w <= weeks; w++) {
      out.add(
        CareCourseWeekOutline(
          weekNumber: w,
          title: ar ? 'الأسبوع $w' : 'Week $w',
          bullets: _weekBullets(kind, w, weeks, focusHint, ar: ar),
        ),
      );
    }
    return out;
  }

  static List<String> _weekBullets(
    CareCourseKind kind,
    int week,
    int total,
    String focusHint, {
    required bool ar,
  }) {
    if (ar) {
      if (week == 1) {
        return [
          "ثبّتي غسول لطيف ومرطب أساسي كل يوم.",
          "ركّزي على: $focusHint — من غير خطوات زيادة.",
        ];
      }
      if (week == total) {
        return [
          "مراجعة سريعة للروتين قبل إعادة المسح.",
          "حدّدي إيه اللي حسّيتي براحته عشان تكمّلي بعده.",
        ];
      }
      return [
        "استمري على نفس الأساس مع متابعة أسبوعية هادية.",
        "لو حسّيتي بثقل، خفّفي خطوة.",
      ];
    }
    if (week == 1) {
      return [
        'Lock in a gentle cleanser and daily moisturizer.',
        "Keep focus on: $focusHint — no extra steps yet.",
      ];
    }
    if (week == total) {
      return [
        'Light routine review before your re-scan reminder.',
        'Note what felt comfortable so you can keep it.',
      ];
    }
    return [
      'Stay consistent; check in gently mid-week.',
      'If anything feels heavy, drop one step.',
    ];
  }
}

class _ScoreBucket {
  const _ScoreBucket(this.key, this.score);
  final String key;
  final int score;
}
