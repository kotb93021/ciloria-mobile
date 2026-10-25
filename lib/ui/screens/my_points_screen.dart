import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/points_models.dart';
import '../../providers/points_provider.dart';
import '../../utils/points_labels.dart';
import '../theme.dart';
import 'rewards_screen.dart';

/// "نقاطي" — balance, missions, streak, ledger.
class MyPointsScreen extends StatefulWidget {
  const MyPointsScreen({super.key});

  @override
  State<MyPointsScreen> createState() => _MyPointsScreenState();
}

class _MyPointsScreenState extends State<MyPointsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PointsProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = context.watch<PointsProvider>();
    final balance = points.balance;

    return Scaffold(
      appBar: AppBar(title: const Text('نقاطي')),
      body: RefreshIndicator(
        onRefresh: () => points.refresh(),
        child: _buildBody(theme, points, balance),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    PointsProvider points,
    PointsBalance? balance,
  ) {
    if (points.isLoading && balance == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }
    if (points.errorMessage != null && balance == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        children: [
          const SizedBox(height: 80),
          Text(
            points.errorMessage!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              onPressed: () => points.refresh(),
              child: const Text('حاولي تاني'),
            ),
          ),
        ],
      );
    }
    if (balance == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        children: [
          const SizedBox(height: 80),
          Text(
            'النقاط لسه مش جاهزة على السيرفر ده',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: SeraColors.textSecondary,
            ),
          ),
        ],
      );
    }

    final progress = balance.levelProgress;
    final remaining = progress.pointsToNext;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingSm,
        SeraColors.spacingMd,
        SeraColors.spacingLg,
      ),
      children: [
        _BalanceCard(balance: balance, progress: progress, remaining: remaining),
        const SizedBox(height: SeraColors.spacingMd),
        _StreakCard(streak: balance.streak),
        const SizedBox(height: SeraColors.spacingMd),
        _MissionsCard(missions: balance.today.missions),
        const SizedBox(height: SeraColors.spacingMd),
        _WeekCard(week: balance.week),
        const SizedBox(height: SeraColors.spacingMd),
        _LedgerCard(events: points.ledger),
        const SizedBox(height: SeraColors.spacingMd),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RewardsScreen()),
              );
            },
            icon: const Icon(Icons.card_giftcard_rounded),
            label: const Text('المكافآت'),
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.progress,
    required this.remaining,
  });

  final PointsBalance balance;
  final PointsLevelProgress progress;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final levelDisplay = balance.level + 1;
    return Card(
      elevation: 0,
      color: SeraColors.lightPink,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      ),
      child: Padding(
        padding: SeraColors.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${balance.spendableBalance} نقطة',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: SeraColors.blushPinkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'المستوى $levelDisplay',
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.textBody,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: progress.isMaxLevel
                  ? 'وصلتي لأعلى مستوى'
                  : 'تقدم المستوى، باقي $remaining نقطة',
              value: '${(progress.progressRatio * 100).round()}٪',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress.progressRatio,
                  minHeight: 10,
                  backgroundColor: SeraColors.creamDark,
                  color: SeraColors.blushPinkDeep,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              progress.isMaxLevel
                  ? 'وصلتي لأعلى مستوى'
                  : 'باقي $remaining نقطة للمستوى الجاي',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});
  final PointsStreak streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = streak.current >= 1
        ? 'سلسلتك ${streak.current} يوم'
        : 'ابدئي سلسلتك النهارده بأي روتين';
    return Card(
      elevation: 0,
      color: SeraColors.sageGreenLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      ),
      child: Padding(
        padding: SeraColors.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.local_fire_department_rounded,
                    color: SeraColors.darkSage),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: SeraColors.textBody,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (streak.graceAvailable) ...[
              const SizedBox(height: 8),
              Text(
                'عندك يوم راحة الأسبوع ده، لو فاتك يوم السلسلة مش هتتكسر',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MissionsCard extends StatelessWidget {
  const _MissionsCard({required this.missions});
  final List<PointsMission> missions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = missions.where((m) {
      return const {
        'app_open',
        'routine_morning',
        'routine_evening',
        'scan_daily',
      }.contains(m.eventType);
    }).toList();
    return Card(
      elevation: 0,
      color: SeraColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        side: const BorderSide(color: SeraColors.creamDark),
      ),
      child: Padding(
        padding: SeraColors.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'مهام النهارده',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final m in shown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      m.done
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      color: m.done
                          ? SeraColors.safeGreen
                          : SeraColors.textSecondary,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        pointsMissionLabel(m.eventType),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    Text(
                      '+${m.points}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.blushPinkDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week});
  final PointsWeek week;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = week.goal <= 0 ? 5 : week.goal;
    final ratio = (week.routineDays / goal).clamp(0.0, 1.0);
    return Card(
      elevation: 0,
      color: SeraColors.creamDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      ),
      child: Padding(
        padding: SeraColors.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'هدف الأسبوع',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${week.routineDays} من $goal أيام روتين الأسبوع ده',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: SeraColors.surfaceWhite,
                color: SeraColors.sageGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerCard extends StatelessWidget {
  const _LedgerCard({required this.events});
  final List<PointsLedgerEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: SeraColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        side: const BorderSide(color: SeraColors.creamDark),
      ),
      child: Padding(
        padding: SeraColors.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'آخر نشاط',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (events.isEmpty)
              Text(
                'لسه مفيش نشاط',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                ),
              )
            else
              for (final e in events.take(30))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pointsLedgerLabel(e.eventType),
                              style: theme.textTheme.bodyLarge,
                            ),
                            Text(
                              pointsRelativeDay(e.dayKey),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: SeraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '+${e.points}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: SeraColors.blushPinkDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
