import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/treatment_course.dart';
import '../../providers/treatment_course_provider.dart';
import '../../utils/feature_gate.dart';
import '../screens/face_scan_screen.dart';
import '../screens/treatment_compare_screen.dart';
import '../theme.dart';

class TreatmentProgressCard extends StatelessWidget {
  const TreatmentProgressCard({super.key});

  static const _gold = SeraColors.vipGold;
  static const _goldDeep = SeraColors.vipGoldDeep;

  @override
  Widget build(BuildContext context) {
    final course = context.watch<TreatmentCourseProvider>().course;
    if (course == null) {
      return const SizedBox.shrink();
    }
    if (course.hasEnded && course.endCardDismissed) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        0,
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            SeraColors.vipGoldSoft,
            SeraColors.cream,
            SeraColors.vipGoldSoft,
          ],
        ),
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        border: Border.all(color: _gold.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(SeraColors.radiusLg),
          onTap: () => _onTap(context, course),
          child: Padding(
            padding: const EdgeInsets.all(SeraColors.spacingMd),
            child: course.isActive
                ? _ActiveBody(course: course, l10n: l10n, theme: theme)
                : _EndedBody(course: course, l10n: l10n, theme: theme),
          ),
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context, TreatmentCourse course) async {
    if (course.isActive) {
      final allowed = await ensureVipAccess(context);
      if (!allowed || !context.mounted) {
        return;
      }
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const FaceScanScreen()));
      return;
    }

    if (course.canShowBeforeAfter) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TreatmentCompareScreen(course: course),
        ),
      );
      return;
    }

    await context.read<TreatmentCourseProvider>().dismissEndCard();
  }
}

class _ActiveBody extends StatelessWidget {
  const _ActiveBody({
    required this.course,
    required this.l10n,
    required this.theme,
  });

  final TreatmentCourse course;
  final AppLocalizations l10n;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('💛', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.treatmentCourseActiveTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: TreatmentProgressCard._goldDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              l10n.treatmentCourseDayLabel(
                course.dayNumber,
                TreatmentCourse.durationDays,
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: TreatmentProgressCard._goldDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          course.focus.isEmpty ? course.courseTitle : course.focus,
          style: theme.textTheme.bodySmall?.copyWith(
            color: SeraColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: course.progress,
            minHeight: 8,
            backgroundColor: TreatmentProgressCard._gold.withValues(alpha: 0.2),
            color: TreatmentProgressCard._goldDeep,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.treatmentCourseCheckInsLabel(course.checkIns.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: TreatmentProgressCard._goldDeep,
                ),
              ),
            ),
            Text(
              l10n.treatmentCourseContinueCta,
              style: theme.textTheme.labelLarge?.copyWith(
                color: TreatmentProgressCard._goldDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: TreatmentProgressCard._goldDeep,
            ),
          ],
        ),
      ],
    );
  }
}

class _EndedBody extends StatelessWidget {
  const _EndedBody({
    required this.course,
    required this.l10n,
    required this.theme,
  });

  final TreatmentCourse course;
  final AppLocalizations l10n;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final unlock = course.canShowBeforeAfter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.treatmentCourseEndedTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: TreatmentProgressCard._goldDeep,
            fontWeight: FontWeight.w700,
          ),
          softWrap: true,
          maxLines: 2,
        ),
        const SizedBox(height: 6),
        Text(
          unlock
              ? l10n.treatmentCourseEndedBody
              : l10n.treatmentCourseEndedNeedMore,
          style: theme.textTheme.bodySmall?.copyWith(
            color: SeraColors.textSecondary,
            height: 1.4,
          ),
        ),
        if (unlock) ...[
          const SizedBox(height: 8),
          Text(
            l10n.treatmentCourseCompareTitle,
            style: theme.textTheme.labelLarge?.copyWith(
              color: TreatmentProgressCard._goldDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}
