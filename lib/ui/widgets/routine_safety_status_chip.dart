import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/routine_safety_status.dart';
import '../theme.dart';

/// Home/profile entry chip for Routine Safety (min 48px touch target).
class RoutineSafetyStatusChip extends StatelessWidget {
  const RoutineSafetyStatusChip({
    super.key,
    required this.state,
    required this.tipCount,
    required this.onTap,
  });

  final RoutineSafetyChipState state;
  final int tipCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final label = switch (state) {
      RoutineSafetyChipState.grey => l10n.routineSafetyChipGrey,
      RoutineSafetyChipState.calm => l10n.routineSafetyChipCalm,
      RoutineSafetyChipState.amber => l10n.routineSafetyChipAmber(tipCount),
      RoutineSafetyChipState.amberRed => l10n.routineSafetyChipAmberRed,
    };
    final (Color bg, Color border, Color fg, IconData icon) = switch (state) {
      RoutineSafetyChipState.grey => (
          SeraColors.creamDark,
          SeraColors.textSecondary.withValues(alpha: 0.35),
          SeraColors.textSecondary,
          Icons.spa_outlined,
        ),
      RoutineSafetyChipState.calm => (
          SeraColors.safeGreenBg,
          SeraColors.safeGreenBorder,
          SeraColors.safeGreen,
          Icons.check_circle_outline_rounded,
        ),
      RoutineSafetyChipState.amber => (
          SeraColors.warningAmberBg,
          SeraColors.warningAmberBorder,
          SeraColors.warningAmberText,
          Icons.lightbulb_outline_rounded,
        ),
      RoutineSafetyChipState.amberRed => (
          SeraColors.warningRedBg,
          SeraColors.warningRedBorder,
          SeraColors.warningRedText,
          Icons.priority_high_rounded,
        ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
