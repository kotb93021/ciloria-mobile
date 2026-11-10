import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/care_course.dart';
import '../../utils/care_course_planner.dart';
import '../theme.dart';

/// Face-scan result CTAs by score (PROMPT 43B).
class CareCourseCtaRow extends StatelessWidget {
  const CareCourseCtaRow({
    super.key,
    required this.score,
    required this.active,
    required this.onStartCare,
    required this.onStartImprovement,
    required this.onStartMaintenance,
  });

  final int score;
  final bool active;
  final VoidCallback onStartCare;
  final VoidCallback onStartImprovement;
  final VoidCallback onStartMaintenance;

  @override
  Widget build(BuildContext context) {
    if (active) return const SizedBox.shrink();
    final l10n = context.l10n;
    final mode = CareCoursePlanner.ctaModeForScore(score);

    if (mode == CareCourseCtaMode.careOnly) {
      return FilledButton(
        key: const Key('care_course_cta_care'),
        onPressed: onStartCare,
        style: FilledButton.styleFrom(
          backgroundColor: SeraColors.sageGreenDeep,
          minimumSize: const Size.fromHeight(50),
        ),
        child: Text(l10n.careCourseStartCareCta),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          key: const Key('care_course_cta_improvement'),
          onPressed: onStartImprovement,
          style: FilledButton.styleFrom(
            backgroundColor: SeraColors.sageGreenDeep,
            minimumSize: const Size.fromHeight(48),
          ),
          child: Text(l10n.careCourseStartImprovementCta),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('care_course_cta_maintenance'),
          onPressed: onStartMaintenance,
          style: OutlinedButton.styleFrom(
            foregroundColor: SeraColors.sageGreenDeep,
            side: BorderSide(
              color: SeraColors.sageGreenDeep.withValues(alpha: 0.55),
            ),
            minimumSize: const Size.fromHeight(48),
          ),
          child: Text(l10n.careCourseStartMaintenanceCta),
        ),
      ],
    );
  }
}
