import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/cycle_timeline.dart';
import '../theme.dart';

CyclePhase? cyclePhaseFromKey(String? key) {
  return switch ((key ?? '').toLowerCase()) {
    'menstrual' => CyclePhase.menstrual,
    'follicular' => CyclePhase.follicular,
    'ovulation' => CyclePhase.ovulation,
    'luteal' => CyclePhase.luteal,
    _ => null,
  };
}

String cyclePhaseEmoji(CyclePhase phase) {
  return switch (phase) {
    CyclePhase.menstrual => '🌸',
    CyclePhase.follicular => '🌱',
    CyclePhase.ovulation => '✨',
    CyclePhase.luteal => '🌙',
  };
}

Color cyclePhaseColor(CyclePhase phase) {
  return switch (phase) {
    CyclePhase.menstrual => SeraColors.primaryPink,
    CyclePhase.follicular => SeraColors.sageGreen,
    CyclePhase.ovulation => SeraColors.lightPink,
    CyclePhase.luteal => SeraColors.darkSage,
  };
}

String cyclePhaseLabel(AppLocalizations l10n, CyclePhase phase) {
  return switch (phase) {
    CyclePhase.menstrual => l10n.cyclePhaseMenstrual,
    CyclePhase.follicular => l10n.cyclePhaseFollicular,
    CyclePhase.ovulation => l10n.cyclePhaseOvulation,
    CyclePhase.luteal => l10n.cyclePhaseLuteal,
  };
}

String cycleRoutineBannerReason(AppLocalizations l10n, CyclePhase phase) {
  return switch (phase) {
    CyclePhase.menstrual => l10n.routineCycleReasonMenstrual,
    CyclePhase.follicular => l10n.routineCycleReasonFollicular,
    CyclePhase.ovulation => l10n.routineCycleReasonOvulation,
    CyclePhase.luteal => l10n.routineCycleReasonLuteal,
  };
}

/// Compact phase chip for the routine header.
class CyclePhaseBadge extends StatelessWidget {
  const CyclePhaseBadge({
    super.key,
    required this.phase,
    this.onTap,
  });

  final CyclePhase phase;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = cyclePhaseColor(phase);
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(cyclePhaseEmoji(phase), style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            cyclePhaseLabel(l10n, phase),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: SeraColors.sageGreenDeep,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return child;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: child,
    );
  }
}

/// Dismissible transparency banner when routine was adjusted for cycle phase.
class CycleRoutineBanner extends StatelessWidget {
  const CycleRoutineBanner({
    super.key,
    required this.phase,
    required this.onDismiss,
  });

  final CyclePhase phase;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final color = cyclePhaseColor(phase);
    final phaseName = cyclePhaseLabel(l10n, phase);
    final reason = cycleRoutineBannerReason(l10n, phase);

    return Material(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(cyclePhaseEmoji(phase), style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.routineCycleBanner(phaseName, reason),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                  height: 1.45,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.routineCycleBannerDismiss,
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded, size: 20),
              color: SeraColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
