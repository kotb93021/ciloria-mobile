import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/ingredient_conflict.dart';
import '../../models/subscription_tier.dart';
import '../theme.dart';
import 'feature_gate_widget.dart';

/// Soft red/orange warning cards for VIP ingredient conflicts.
class IngredientConflictBannerList extends StatelessWidget {
  const IngredientConflictBannerList({
    super.key,
    required this.conflicts,
    this.title,
  });

  final List<IngredientConflict> conflicts;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (conflicts.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title ?? l10n.conflictCheckerTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: SeraColors.blushPinkDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: SeraColors.spacingSm),
        ...conflicts.map((conflict) => _ConflictCard(conflict: conflict)),
      ],
    );
  }
}

/// Small VIP teaser when scan soft-gates conflict results to an empty list.
class IngredientConflictVipBadge extends StatelessWidget {
  const IngredientConflictVipBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => FeatureGateWidget.showUpgradeSheet(
          context,
          requiredTier: SubscriptionTier.vip,
        ),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: SeraColors.vipGoldSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: SeraColors.vipGold.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
                  l10n.conflictCheckerVipBadge,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: SeraColors.vipGoldDeep,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.conflict});

  final IngredientConflict conflict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final high = conflict.isHigh;
    final bg = high ? SeraColors.warningRedBg : SeraColors.warningAmberBg;
    final border = high
        ? SeraColors.warningRedBorder
        : SeraColors.warningAmberBorder;
    final accentColor = high
        ? SeraColors.warningRedText
        : SeraColors.warningAmberText;

    return Container(
      margin: const EdgeInsets.only(bottom: SeraColors.spacingSm),
      padding: const EdgeInsets.all(SeraColors.spacingSm + 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(color: border.withValues(alpha: 0.85)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            high ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            color: accentColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conflict.message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: accentColor,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (conflict.reason.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    conflict.reason,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
