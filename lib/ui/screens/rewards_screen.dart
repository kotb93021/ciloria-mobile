import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/points_models.dart';
import '../../providers/points_provider.dart';
import '../theme.dart';

/// "المكافآت" — placeholder catalog (coming soon).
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
      context.read<PointsProvider>().loadRewards();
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
    final points = context.watch<PointsProvider>();
    final rewards = points.rewards;

    return Scaffold(
      appBar: AppBar(title: const Text('المكافآت')),
      body: ListView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        children: [
          Text(
            'المكافآت لسه بتتجهز',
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
                'هنضيف المكافآت دي قريبًا',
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
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('المكافآت دي لسه بتتجهز'),
                    ),
                  );
                },
              ),
              const SizedBox(height: SeraColors.spacingSm),
            ],
          const SizedBox(height: SeraColors.spacingLg),
          Text(
            'النقاط للاستخدام جوه التطبيق وملهاش قيمة نقدية.',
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
    required this.onTap,
  });

  final RewardItem reward;
  final IconData icon;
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
                            reward.title,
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
                            'قريبًا',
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
                      reward.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                    // cost_points null → show NO cost
                    if (reward.costPoints != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${reward.costPoints} نقطة',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: null,
                        child: const Text('قريبًا'),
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
