import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/points_models.dart';
import '../../providers/points_provider.dart';
import '../../utils/points_labels.dart';
import '../theme.dart';
import 'rewards_screen.dart';

/// Points balance, missions, streak, ledger.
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
    final l10n = context.l10n;
    final points = context.watch<PointsProvider>();
    final balance = points.balance;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.myPointsTitle)),
      body: RefreshIndicator(
        onRefresh: () => points.refresh(),
        child: _buildBody(theme, l10n, points, balance),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    AppLocalizations l10n,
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
            points.errorMessage == 'points_load_error'
                ? l10n.pointsLoadError
                : (points.errorMessage ?? l10n.pointsLoadError),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              onPressed: () => points.refresh(),
              child: Text(l10n.pointsRetry),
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
            l10n.pointsUnavailable,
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
        _BalanceCard(
          balance: balance,
          progress: progress,
          remaining: remaining,
          l10n: l10n,
        ),
        const SizedBox(height: SeraColors.spacingMd),
        _StreakCard(streak: balance.streak, l10n: l10n),
        const SizedBox(height: SeraColors.spacingMd),
        _MissionsCard(missions: balance.today.missions, l10n: l10n),
        const SizedBox(height: SeraColors.spacingMd),
        _WeekCard(week: balance.week, l10n: l10n),
        const SizedBox(height: SeraColors.spacingMd),
        _LedgerCard(events: points.ledger, l10n: l10n),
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
            label: Text(l10n.rewardsTitle),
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
    required this.l10n,
  });

  final PointsBalance balance;
  final PointsLevelProgress progress;
  final int remaining;
  final AppLocalizations l10n;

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
              '${balance.spendableBalance} ${l10n.pointsUnit}',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: SeraColors.blushPinkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.pointsLevel(levelDisplay),
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.textBody,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: progress.isMaxLevel
                  ? l10n.pointsMaxLevel
                  : l10n.pointsProgressSemantics(remaining),
              value: '${(progress.progressRatio * 100).round()}%',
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
                  ? l10n.pointsMaxLevel
                  : l10n.pointsProgressRemaining(remaining),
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
  const _StreakCard({required this.streak, required this.l10n});
  final PointsStreak streak;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = streak.current >= 1
        ? l10n.pointsStreakTitle(streak.current)
        : l10n.pointsStreakStart;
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
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: SeraColors.darkSage,
                ),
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
                l10n.pointsStreakGrace,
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
  const _MissionsCard({required this.missions, required this.l10n});
  final List<PointsMission> missions;
  final AppLocalizations l10n;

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
              l10n.pointsMissionsToday,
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
                        pointsMissionLabel(m.eventType, l10n),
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
  const _WeekCard({required this.week, required this.l10n});
  final PointsWeek week;
  final AppLocalizations l10n;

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
              l10n.pointsWeekGoal,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.pointsWeekProgress(week.routineDays, goal),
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
  const _LedgerCard({required this.events, required this.l10n});
  final List<PointsLedgerEvent> events;
  final AppLocalizations l10n;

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
              l10n.pointsRecentActivity,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (events.isEmpty)
              Text(
                l10n.pointsNoActivity,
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
                              pointsLedgerLabel(e.eventType, l10n),
                              style: theme.textTheme.bodyLarge,
                            ),
                            Text(
                              pointsRelativeDay(e.dayKey, l10n),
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
