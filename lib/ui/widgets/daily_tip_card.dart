import 'package:flutter/material.dart';

import '../../data/weather_service.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Daily tip text + optional expandable 6-day weather outlook with actions.
class DailyTipCard extends StatefulWidget {
  const DailyTipCard({
    super.key,
    required this.tip,
    this.week = const [],
    this.isOutdated = false,
  });

  final String tip;
  final List<WeatherDayOutlook> week;
  final bool isOutdated;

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
          Text(
            l10n.homeExpertAdvice.replaceAll(' 💡', ''),
            style: theme.textTheme.titleSmall?.copyWith(
              color: SeraColors.sageGreenDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            widget.tip,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              height: 1.45,
            ),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 16,
                color: SeraColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.dailyTipUpdatesAfterMidnight,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: SeraColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          if (widget.isOutdated) ...[
            const SizedBox(height: 4),
            Text(
              l10n.dailyTipMayBeOutdated,
              style: theme.textTheme.labelSmall?.copyWith(
                color: SeraColors.warmOrange,
                height: 1.3,
              ),
            ),
          ],
          if (hasWeek) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  foregroundColor: SeraColors.blushPinkDeep,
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
                  _expanded ? l10n.weatherWeekHide : l10n.weatherWeekShow,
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
                child: _WeekActionList(days: widget.week),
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

class _WeekActionList extends StatelessWidget {
  const _WeekActionList({required this.days});

  final List<WeatherDayOutlook> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final topScore =
        days.map((d) => d.attentionScore).fold<int>(0, (a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.weatherWeekHeading,
          style: theme.textTheme.titleSmall?.copyWith(
            color: SeraColors.blushPinkDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (final day in days) ...[
          _DayActionRow(
            day: day,
            highlight: topScore > 0 && day.attentionScore == topScore,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _DayActionRow extends StatelessWidget {
  const _DayActionRow({required this.day, required this.highlight});

  final WeatherDayOutlook day;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final action = weatherDayActionHintL10n(day, l10n);
    final label = l10n.weatherWeekdayShort(day.date.weekday);
    final color = highlight ? SeraColors.blushPinkDeep : SeraColors.sageGreenDeep;
    final bg = highlight
        ? SeraColors.primaryPink.withValues(alpha: 0.12)
        : SeraColors.sageGreenLight.withValues(alpha: 0.4);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        border: highlight
            ? Border.all(color: SeraColors.blushPink.withValues(alpha: 0.5))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              action,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textBody,
                height: 1.35,
                fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (highlight)
            Icon(Icons.priority_high_rounded, size: 18, color: color),
        ],
      ),
    );
  }
}
