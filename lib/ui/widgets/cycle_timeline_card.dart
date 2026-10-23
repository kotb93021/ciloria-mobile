import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/cycle_timeline.dart';
import '../theme.dart';

class CycleTimelineCard extends StatelessWidget {
  const CycleTimelineCard({super.key, required this.profile});

  final Map<String, dynamic>? profile;

  @override
  Widget build(BuildContext context) {
    final snapshot = CycleTimeline.fromProfile(profile);
    if (snapshot == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final l10n = context.l10n;
    final accent = _phaseColor(snapshot.phase);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        0,
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
      ),
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.creamDark,
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _phaseEmoji(snapshot.phase),
                style: const TextStyle(fontSize: 22),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.cycleTimelineTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.cycleTimelineDay(
                  snapshot.dayInCycle,
                  snapshot.cycleLength,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SeraColors.darkSage.withValues(alpha: 0.55),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            _phaseLabel(l10n, snapshot.phase),
            style: theme.textTheme.titleSmall?.copyWith(
              color: SeraColors.darkSage,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _phaseHint(l10n, snapshot.phase),
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.darkSage.withValues(alpha: 0.55),
              height: 1.35,
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: snapshot.progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: accent.withValues(alpha: 0.12),
              color: accent,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatChip(
                  label: l10n.cycleTimelineLeftInPhase,
                  value: l10n.cycleTimelineDaysCount(snapshot.daysLeftInPhase),
                  color: accent,
                  fill: SeraColors.creamSage,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatChip(
                  label: l10n.cycleTimelineUntilPeriod,
                  value: l10n.cycleTimelineDaysCount(snapshot.daysUntilPeriod),
                  color: SeraColors.blushPinkDeep,
                  fill: SeraColors.creamBlush,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _phaseEmoji(CyclePhase phase) {
    return switch (phase) {
      CyclePhase.menstrual => '🌸',
      CyclePhase.follicular => '🌱',
      CyclePhase.ovulation => '✨',
      CyclePhase.luteal => '🌙',
    };
  }

  static Color _phaseColor(CyclePhase phase) {
    return switch (phase) {
      CyclePhase.menstrual => SeraColors.blushPinkDeep,
      CyclePhase.follicular => SeraColors.sageGreen,
      CyclePhase.ovulation => SeraColors.lightPink,
      CyclePhase.luteal => SeraColors.darkSage,
    };
  }

  static String _phaseLabel(AppLocalizations l10n, CyclePhase phase) {
    return switch (phase) {
      CyclePhase.menstrual => l10n.cyclePhaseMenstrual,
      CyclePhase.follicular => l10n.cyclePhaseFollicular,
      CyclePhase.ovulation => l10n.cyclePhaseOvulation,
      CyclePhase.luteal => l10n.cyclePhaseLuteal,
    };
  }

  static String _phaseHint(AppLocalizations l10n, CyclePhase phase) {
    return switch (phase) {
      CyclePhase.menstrual => l10n.cycleHintMenstrual,
      CyclePhase.follicular => l10n.cycleHintFollicular,
      CyclePhase.ovulation => l10n.cycleHintOvulation,
      CyclePhase.luteal => l10n.cycleHintLuteal,
    };
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
    required this.fill,
  });

  final String label;
  final String value;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
