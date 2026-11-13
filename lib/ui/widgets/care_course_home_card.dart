import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../utils/care_course_readiness.dart';
import '../screens/care_course_screen.dart';
import '../screens/scan_screen.dart';
import '../theme.dart';

/// Reloads scan history so passed-check counts (readiness, builder) follow new scans.
Future<void> reloadScanHistoryAfterScan(BuildContext context) async {
  final token = context.read<AuthProvider>().token;
  if (token == null) return;
  await context.read<ScanHistoryProvider>().loadHistory(
        token: token,
        languageCode: context.read<LanguageProvider>().locale.languageCode,
        limit: 50,
        days: 120,
      );
}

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
    final readiness = computeCareCourseReadiness(
      course,
      context.watch<ScanHistoryProvider>().items,
    );

    return Container(
      key: const Key('care_course_home_card'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        0,
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
      ),
      decoration: BoxDecoration(
        color: SeraColors.sageGreenLight.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.sageGreenDeep.withValues(alpha: 0.35),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CareCourseScreen(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SeraColors.spacingMd,
                  12,
                  SeraColors.spacingMd,
                  6,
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
            InkWell(
              key: const Key('care_course_readiness'),
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              onTap: () => _showReadinessSheet(context, readiness),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SeraColors.spacingMd,
                  4,
                  SeraColors.spacingMd,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.careCourseReadinessTitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SeraColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          l10n.careCourseReadinessPercent(readiness.percent),
                          key: const Key('care_course_readiness_percent'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SeraColors.sageGreenDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        key: const Key('care_course_readiness_bar'),
                        value: readiness.percent / 100,
                        minHeight: 6,
                        color: SeraColors.sageGreenDeep,
                        backgroundColor: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showReadinessSheet(
    BuildContext context,
    CareCourseReadiness readiness,
  ) async {
    final l10n = context.l10n;
    final scan = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final missing = readiness.missing;
        return SafeArea(
          child: Padding(
            key: const Key('care_course_readiness_sheet'),
            padding: const EdgeInsets.fromLTRB(
              SeraColors.spacingMd,
              0,
              SeraColors.spacingMd,
              SeraColors.spacingMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.careCourseReadinessTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: SeraColors.spacingSm),
                if (missing.isEmpty)
                  Text(l10n.careCourseReadinessAllSet)
                else ...[
                  Text(l10n.careCourseReadinessMissingTitle),
                  const SizedBox(height: SeraColors.spacingSm),
                  for (final cat in missing)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${l10n.ownedProductsCategoryTitle(cat)}',
                        key: Key('care_course_readiness_missing_$cat'),
                      ),
                    ),
                ],
                const SizedBox(height: SeraColors.spacingMd),
                FilledButton.icon(
                  key: const Key('care_course_readiness_scan'),
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l10n.careCourseReadinessScanCta),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (scan != true || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
    if (!context.mounted) return;
    await reloadScanHistoryAfterScan(context);
  }
}
