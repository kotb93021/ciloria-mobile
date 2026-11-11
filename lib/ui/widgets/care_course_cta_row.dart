import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/care_course.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';

/// Face-scan result CTAs by score (PROMPT 46: care vs maintenance only).
class CareCourseCtaRow extends StatelessWidget {
  const CareCourseCtaRow({
    super.key,
    required this.score,
    required this.active,
    required this.onStartCare,
    required this.onStartMaintenance,
    @Deprecated('Improvement type removed in PROMPT 46')
    this.onStartImprovement,
  });

  final int score;
  final bool active;
  final VoidCallback onStartCare;
  final VoidCallback onStartMaintenance;
  final VoidCallback? onStartImprovement;

  @override
  Widget build(BuildContext context) {
    if (active) return const SizedBox.shrink();
    // PROMPT 46D kill switch via GET /profile `care_course_enabled`.
    if (!context.watch<ProfileProvider>().careCourseEnabled) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final kind = CareCourse.kindForScore(score);

    if (kind == CareCourseKind.care) {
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

    return FilledButton(
      key: const Key('care_course_cta_maintenance'),
      onPressed: onStartMaintenance,
      style: FilledButton.styleFrom(
        backgroundColor: SeraColors.sageGreenDeep,
        minimumSize: const Size.fromHeight(50),
      ),
      child: Text(l10n.careCourseStartMaintenanceCta),
    );
  }
}
