import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/irritation_models.dart';
import '../theme.dart';

/// Quiet relative notice — never absolute claims.
class IrritationNoticeCard extends StatelessWidget {
  const IrritationNoticeCard({
    super.key,
    required this.finding,
  });

  final IrritationFinding finding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final body = finding.isIngredient
        ? l10n.irritationNoticeIngredientBody(
            finding.displayName,
            finding.irritationHits,
            finding.totalUses,
          )
        : l10n.irritationNoticeProductBody(
            finding.displayName,
            finding.irritationHits,
            finding.totalUses,
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.creamSage.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.sageGreen.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.spa_outlined,
                size: 20,
                color: SeraColors.sageGreenDeep,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.irritationNoticeTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.sageGreenDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textBody,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
