import 'package:flutter/material.dart';

import '../../data/weather_service.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';
import 'ciloria_badge.dart';

/// Daily tip text + optional expandable 6-day weather icon strip.
class DailyTipCard extends StatefulWidget {
  const DailyTipCard({
    super.key,
    required this.tip,
    this.week = const [],
  });

  final String tip;
  final List<WeatherDayOutlook> week;

  @override
  State<DailyTipCard> createState() => _DailyTipCardState();
}

class _DailyTipCardState extends State<DailyTipCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ciloria = context.sera;
    final l10n = context.l10n;
    final hasWeek = widget.week.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: ciloria.cardFill,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.blushPink.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CiloriaBadge(size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.homeExpertAdvice.replaceAll(' 💡', ''),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.sageGreenDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            widget.tip,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              height: 1.45,
            ),
          ),
          if (hasWeek) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  foregroundColor: SeraColors.blushPinkDeep,
                  // Keep compact horizontal padding (visual); enforce 48×48 tap.
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                icon: Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 20,
                ),
                label: Text(
                  _expanded
                      ? l10n.weatherWeekHide
                      : l10n.weatherWeekShow,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  softWrap: true,
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _WeekIconStrip(days: widget.week),
              ),
              crossFadeState: _expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekIconStrip extends StatelessWidget {
  const _WeekIconStrip({required this.days});

  final List<WeatherDayOutlook> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: _DayChip(
              label: l10n.weatherWeekdayShort(day.date.weekday),
              kind: day.kind,
              warning: day.isWarning,
            ),
          ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.kind,
    required this.warning,
  });

  final String label;
  final WeatherDayKind kind;
  final bool warning;

  IconData get _icon => switch (kind) {
        WeatherDayKind.highUv => Icons.wb_sunny_rounded,
        WeatherDayKind.highHumidity => Icons.water_drop_rounded,
        WeatherDayKind.hotDry => Icons.air_rounded,
        WeatherDayKind.mild => Icons.wb_cloudy_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final color = warning
        ? SeraColors.blushPinkDeep
        : SeraColors.sageGreenDeep;
    final bg = warning
        ? SeraColors.primaryPink.withValues(alpha: 0.14)
        : SeraColors.sageGreenLight.withValues(alpha: 0.55);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: warning
                  ? Border.all(
                      color: SeraColors.primaryPink.withValues(alpha: 0.45),
                    )
                  : null,
            ),
            child: Icon(_icon, size: 22, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: SeraColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
            maxLines: 2,
            softWrap: true,
            textAlign: TextAlign.center,
            overflow: TextOverflow.visible,
          ),
        ],
      ),
    );
  }
}
