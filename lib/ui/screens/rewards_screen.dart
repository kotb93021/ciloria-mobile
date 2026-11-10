import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/points_models.dart';
import '../../providers/points_provider.dart';
import '../../utils/points_labels.dart';
import '../theme.dart';

/// Rewards catalog (coming soon placeholders).
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final points = context.read<PointsProvider>();
      points.setLanguageCode(context.l10n.locale.languageCode);
      points.loadRewards();
    });
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'product':
        return Icons.spa_rounded;
      case 'code':
        return Icons.qr_code_2_rounded;
      case 'coupon':
      default:
        return Icons.local_offer_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final points = context.watch<PointsProvider>();
    final rewards = points.rewards;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rewardsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        children: [
          Text(
            l10n.rewardsPreparing,
            style: theme.textTheme.titleLarge?.copyWith(
              color: SeraColors.blushPinkDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          if (rewards.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                l10n.rewardsComingSoonBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: SeraColors.textSecondary,
                ),
              ),
            )
          else
            for (final r in rewards) ...[
              _RewardCard(
                reward: r,
                icon: _iconFor(r.type),
                l10n: l10n,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.rewardsStillPreparingSnack)),
                  );
                },
              ),
              const SizedBox(height: SeraColors.spacingSm),
            ],
          const SizedBox(height: SeraColors.spacingLg),
          Text(
            l10n.pointsNoCashValue,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.icon,
    required this.l10n,
    required this.onTap,
  });

  final RewardItem reward;
  final IconData icon;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: SeraColors.surfaceWhite,
      borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: SeraColors.cardPadding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SeraColors.radiusMd),
            border: Border.all(color: SeraColors.creamDark),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: SeraColors.blushPinkDeep, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rewardTitleLabel(reward, l10n),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SeraColors.creamDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.languageComingSoon,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: SeraColors.blushPinkDeep,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      rewardDescriptionLabel(reward, l10n),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                    if (reward.costPoints != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${reward.costPoints} ${l10n.pointsUnit}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: null,
                        child: Text(l10n.languageComingSoon),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
