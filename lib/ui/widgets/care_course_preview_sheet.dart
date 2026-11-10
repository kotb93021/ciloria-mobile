import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/care_course.dart';
import '../theme.dart';

/// Preview before starting a care course.
class CareCoursePreviewSheet extends StatelessWidget {
  const CareCoursePreviewSheet({
    super.key,
    required this.plan,
    required this.onStart,
  });

  final CareCoursePlan plan;
  final VoidCallback onStart;

  static Future<void> show(
    BuildContext context, {
    required CareCoursePlan plan,
    required Future<void> Function() onStart,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SeraColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SeraColors.radiusLg),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: CareCoursePreviewSheet(
              plan: plan,
              onStart: () async {
                Navigator.of(ctx).pop();
                await onStart();
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingMd,
        SeraColors.spacingMd,
        SeraColors.spacingLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            plan.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: SeraColors.sageGreenDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.careCoursePreviewDuration(plan.durationWeeks),
            style: theme.textTheme.titleSmall?.copyWith(
              color: SeraColors.textSecondary,
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          Text(
            l10n.careCourseFocusAreasTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...plan.focusAreas.map(
            (area) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SeraColors.sageGreenLight.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      area.category,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: SeraColors.sageGreenDeep,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      area.why,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.careCourseLookForLabel}: ${area.lookFor}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            l10n.careCourseWeeklyOutlineTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...plan.weeklyOutline.map(
            (week) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    week.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  ...week.bullets.map(
                    (b) => Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8, top: 2),
                      child: Text(
                        '• $b',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SeraColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            plan.disclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          FilledButton(
            key: const Key('care_course_start_confirm'),
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: SeraColors.sageGreenDeep,
              minimumSize: const Size.fromHeight(50),
            ),
            child: Text(l10n.careCourseStartConfirm),
          ),
        ],
      ),
    );
  }
}
