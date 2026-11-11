import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/profile_provider.dart';
import '../screens/care_course_screen.dart';
import '../theme.dart';

/// ONE small Home card — only while a care course is active.
class CareCourseHomeCard extends StatelessWidget {
  const CareCourseHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.watch<ProfileProvider>().careCourseEnabled) {
      return const SizedBox.shrink();
    }
    final care = context.watch<CareCourseProvider>();
    final course = care.course;
    if (course == null || !course.isActive) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Material(
      key: const Key('care_course_home_card'),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CareCourseScreen(),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(
            SeraColors.spacingMd,
            0,
            SeraColors.spacingMd,
            SeraColors.spacingSm + 2,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: SeraColors.spacingMd,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: SeraColors.sageGreenLight.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(SeraColors.radiusMd),
            border: Border.all(
              color: SeraColors.sageGreenDeep.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: SeraColors.sageGreenDeep,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.careCourseWeekProgress(
                        course.currentWeek,
                        course.durationWeeks,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: SeraColors.sageGreenDeep.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
