import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../providers/care_course_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../theme.dart';
import '../widgets/chat_entry_button.dart';
import 'face_scan_screen.dart';
import 'owned_products_routine_screen.dart';

class CareCourseScreen extends StatelessWidget {
  const CareCourseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final care = context.watch<CareCourseProvider>();
    final course = care.course;

    if (course == null || !course.isActive) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.careCourseScreenTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(SeraColors.spacingMd),
            child: Text(
              l10n.careCourseNotActive,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    final week = course.thisWeekOutline;

    return Scaffold(
      appBar: AppBar(
        title: Text(course.title),
        actions: [
          TextButton(
            onPressed: () async {
              final stop = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l10n.careCourseStopTitle),
                  content: Text(l10n.careCourseStopBody),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.careCourseStopConfirm),
                    ),
                  ],
                ),
              );
              if (stop == true && context.mounted) {
                await context.read<CareCourseProvider>().stopCourse();
                if (context.mounted) Navigator.of(context).pop();
              }
            },
            child: Text(l10n.careCourseStopCta),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.careCourseWeekProgress(
                course.currentWeek,
                course.durationWeeks,
              ),
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.sageGreenDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: course.currentWeek / course.durationWeeks,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: SeraColors.sageGreenLight,
              color: SeraColors.sageGreenDeep,
            ),
            const SizedBox(height: SeraColors.spacingLg),
            Text(
              l10n.careCourseFocusAreasTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...course.focusAreas.map(
              (area) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SeraColors.sageGreenLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // PROMPT 46D — server labels only (never category/concern codes).
                      Text(
                        area.displayCategory,
                        key: Key('care_course_focus_category_${area.category}'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: SeraColors.sageGreenDeep,
                        ),
                      ),
                      if (area.displayConcernLabels.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final label in area.displayConcernLabels)
                              Container(
                                key: Key('care_course_focus_concern_$label'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: SeraColors.sageGreenDeep
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: SeraColors.sageGreenDeep,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        area.reason,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SeraColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      if (area.lookFor.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        ...area.lookFor.take(3).map(
                              (b) => Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  '• $b',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            Text(
              l10n.careCourseThisWeekTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (week != null) ...[
              Text(
                week.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              ...week.bullets.map(
                (b) => Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4, top: 4),
                  child: Text(
                    '• $b',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SeraColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: SeraColors.spacingLg),
            OutlinedButton.icon(
              key: const Key('care_course_prefill_routine'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => OwnedProductsRoutineScreen(
                      prefillGoals: [
                        for (final area in course.focusAreas) ...area.concerns,
                      ],
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(l10n.careCoursePrefillRoutineCta),
              style: OutlinedButton.styleFrom(
                foregroundColor: SeraColors.sageGreenDeep,
                side: BorderSide(
                  color: SeraColors.sageGreenDeep.withValues(alpha: 0.5),
                ),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            ChatEntryButton(
              key: const Key('care_course_chat_entry'),
              source: ChatSource.course,
              chatContext: buildCareCourseChatContext(course: course),
              label: l10n.careCourseAskChat,
            ),
            const SizedBox(height: SeraColors.spacingMd),
            OutlinedButton.icon(
              key: const Key('care_course_rescan_face'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FaceScanScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.face_retouching_natural_outlined),
              label: Text(l10n.careCourseRescanCta),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              l10n.careCourseRescanReminderNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
