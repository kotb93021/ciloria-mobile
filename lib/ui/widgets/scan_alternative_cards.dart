import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_analysis_result.dart';
import '../../utils/scan_copy_templates.dart';
import '../theme.dart';

class SeraAlternativesSection extends StatelessWidget {
  const SeraAlternativesSection({
    super.key,
    required this.alternatives,
    this.skinType = '',
  });

  final List<RecommendedAlternative> alternatives;
  final String skinType;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final sorted = [...alternatives];
    const order = ['best_overall', 'best_value', 'best_budget'];
    sorted.sort((a, b) {
      final ai = order.indexOf(a.categoryKey);
      final bi = order.indexOf(b.categoryKey);
      return (ai == -1 ? 99 : ai).compareTo(bi == -1 ? 99 : bi);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: SeraColors.spacingMd),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SeraColors.spacingMd,
            vertical: SeraColors.spacingSm + 4,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colorScheme.primaryContainer.withValues(alpha: 0.85),
                colorScheme.secondaryContainer.withValues(alpha: 0.5),
              ],
            ),
            borderRadius: BorderRadius.circular(SeraColors.radiusMd),
          ),
          child: Text(
            l10n.scanAlternativesTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.start,
            softWrap: true,
            maxLines: 2,
          ),
        ),
        const SizedBox(height: SeraColors.spacingSm + 2),
        ...sorted.asMap().entries.map(
          (entry) => _AlternativeProductCard(
            alternative: entry.value,
            index: entry.key,
            skinType: skinType,
          ),
        ),
      ],
    );
  }
}

class _AlternativeProductCard extends StatefulWidget {
  const _AlternativeProductCard({
    required this.alternative,
    required this.index,
    this.skinType = '',
  });

  final RecommendedAlternative alternative;
  final int index;
  final String skinType;

  @override
  State<_AlternativeProductCard> createState() =>
      _AlternativeProductCardState();
}

class _AlternativeProductCardState extends State<_AlternativeProductCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    Future<void>.delayed(Duration(milliseconds: 80 * widget.index), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _BadgeStyle _badgeFor(String key) {
    return switch (key) {
      'best_overall' => const _BadgeStyle(
        bg: SeraColors.lightPink,
        border: SeraColors.blushPinkDeep,
        text: SeraColors.blushPinkDeep,
      ),
      'best_value' => const _BadgeStyle(
        bg: SeraColors.safeGreenBg,
        border: SeraColors.safeGreenBorder,
        text: SeraColors.safeGreen,
      ),
      'best_budget' => const _BadgeStyle(
        bg: SeraColors.vipGoldSoft,
        border: SeraColors.vipGold,
        text: SeraColors.vipGoldDeep,
      ),
      _ => const _BadgeStyle(
        bg: SeraColors.inputFill,
        border: SeraColors.textSecondary,
        text: SeraColors.textPrimary,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final alt = widget.alternative;
    final badge = _badgeFor(alt.categoryKey);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: SeraColors.spacingSm + 2),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(SeraColors.radiusMd + 2),
            boxShadow: SeraColors.cardShadow,
            border: Border.all(color: badge.border.withValues(alpha: 0.65)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SeraColors.radiusMd + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SeraColors.spacingMd,
                    vertical: SeraColors.spacingSm,
                  ),
                  color: badge.bg,
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 18, color: badge.text),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.alternativeCategoryLabel(alt.categoryKey),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: badge.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(SeraColors.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alt.productName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (alt.brand.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          alt.brand,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: SeraColors.spacingSm),
                      Text(
                        ScanCopyTemplates.alternativeReason(
                          l10n,
                          alt,
                          skinType: widget.skinType,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.bg,
    required this.border,
    required this.text,
  });

  final Color bg;
  final Color border;
  final Color text;
}
