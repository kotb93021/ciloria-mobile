import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_analysis_result.dart';
import '../screens/scan_screen.dart';
import '../theme.dart';

class SeraAlternativesSection extends StatelessWidget {
  const SeraAlternativesSection({
    super.key,
    required this.alternatives,
    this.skinType = '',
    this.onScanBeforeBuy,
  });

  final List<RecommendedAlternative> alternatives;
  final String skinType;

  /// Test seam — defaults to pushing [ScanScreen].
  final VoidCallback? onScanBeforeBuy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final sorted = alternatives.where((a) => a.hasCriteria).toList();
    const order = ['best_overall', 'best_value', 'best_budget'];
    sorted.sort((a, b) {
      final ai = order.indexOf(a.categoryKey);
      final bi = order.indexOf(b.categoryKey);
      return (ai == -1 ? 99 : ai).compareTo(bi == -1 ? 99 : bi);
    });

    if (sorted.isEmpty) {
      return const SizedBox.shrink();
    }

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
            maxLines: 3,
          ),
        ),
        const SizedBox(height: SeraColors.spacingSm),
        Text(
          l10n.scanAlternativesHonestLine,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
          softWrap: true,
        ),
        const SizedBox(height: SeraColors.spacingSm + 2),
        ...sorted.asMap().entries.map(
          (entry) => _AlternativeCriteriaCard(
            alternative: entry.value,
            index: entry.key,
            onScanBeforeBuy: onScanBeforeBuy,
          ),
        ),
      ],
    );
  }
}

class _AlternativeCriteriaCard extends StatefulWidget {
  const _AlternativeCriteriaCard({
    required this.alternative,
    required this.index,
    this.onScanBeforeBuy,
  });

  final RecommendedAlternative alternative;
  final int index;
  final VoidCallback? onScanBeforeBuy;

  @override
  State<_AlternativeCriteriaCard> createState() =>
      _AlternativeCriteriaCardState();
}

class _AlternativeCriteriaCardState extends State<_AlternativeCriteriaCard>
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

  void _openScanner(BuildContext context) {
    final custom = widget.onScanBeforeBuy;
    if (custom != null) {
      custom();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final alt = widget.alternative;
    final badge = _badgeFor(alt.categoryKey);
    // AA contrast: deep badge text on soft badge bg; body on surface.
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: SeraColors.textBody,
      height: 1.4,
    );
    final labelStyle = theme.textTheme.labelLarge?.copyWith(
      color: SeraColors.sageGreenDeep,
      fontWeight: FontWeight.w700,
    );

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Semantics(
          container: true,
          label: l10n.alternativeCategoryLabel(alt.categoryKey),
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
                        Icon(Icons.checklist_rtl, size: 18, color: badge.text),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.alternativeCategoryLabel(alt.categoryKey),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: badge.text,
                              fontWeight: FontWeight.w700,
                            ),
                            softWrap: true,
                            maxLines: 2,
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
                        if (alt.productType.trim().isNotEmpty) ...[
                          Text(l10n.scanAltProductTypeLabel, style: labelStyle),
                          const SizedBox(height: 2),
                          Text(
                            alt.productType,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: SeraColors.sageGreenDeep,
                              fontWeight: FontWeight.w600,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: SeraColors.spacingSm),
                        ],
                        if (alt.lookFor.isNotEmpty) ...[
                          Text(l10n.scanAltLookForLabel, style: labelStyle),
                          const SizedBox(height: 4),
                          Text(
                            alt.lookFor.map((e) => '• $e').join('\n'),
                            style: bodyStyle,
                            softWrap: true,
                          ),
                          const SizedBox(height: SeraColors.spacingSm),
                        ],
                        if (alt.avoid.isNotEmpty) ...[
                          Text(l10n.scanAltAvoidLabel, style: labelStyle),
                          const SizedBox(height: 4),
                          Text(
                            alt.avoid.map((e) => '• $e').join('\n'),
                            style: bodyStyle?.copyWith(
                              color: SeraColors.blushPinkDeep,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: SeraColors.spacingSm),
                        ],
                        if (alt.texturePriceHint.trim().isNotEmpty) ...[
                          Text(l10n.scanAltTexturePriceLabel, style: labelStyle),
                          const SizedBox(height: 2),
                          Text(
                            alt.texturePriceHint,
                            style: bodyStyle,
                            softWrap: true,
                          ),
                          const SizedBox(height: SeraColors.spacingSm),
                        ],
                        if (alt.reason.trim().isNotEmpty)
                          Text(
                            alt.reason,
                            style: bodyStyle?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            softWrap: true,
                          ),
                        const SizedBox(height: SeraColors.spacingMd),
                        Semantics(
                          button: true,
                          label: l10n.scanAltScanBeforeBuy,
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _openScanner(context),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                foregroundColor: SeraColors.blushPinkDeep,
                                side: BorderSide(
                                  color: SeraColors.blushPinkDeep
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                              icon: const Icon(Icons.qr_code_scanner, size: 20),
                              label: Text(
                                l10n.scanAltScanBeforeBuy,
                                softWrap: true,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.scanAltScanBeforeBuyHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SeraColors.textSecondary,
                            height: 1.35,
                          ),
                          softWrap: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
