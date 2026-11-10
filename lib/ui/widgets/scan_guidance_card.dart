import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_analysis_result.dart';
import '../screens/scan_screen.dart';
import '../theme.dart';

/// Educational "what to look for" card — never brands, prices, or store links.
class ScanGuidanceCard extends StatelessWidget {
  const ScanGuidanceCard({
    super.key,
    required this.guidance,
    this.onFoundOneScan,
  });

  final ScanGuidance guidance;

  /// Test seam — defaults to pushing [ScanScreen].
  final VoidCallback? onFoundOneScan;

  @override
  Widget build(BuildContext context) {
    if (!guidance.hasContent) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: l10n.scanGuidanceTitle,
      child: Column(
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
              l10n.scanGuidanceTitle,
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
            l10n.scanGuidanceIntro,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
            softWrap: true,
          ),
          if (guidance.why.trim().isNotEmpty) ...[
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              guidance.why,
              key: const Key('scan_guidance_why'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textBody,
                height: 1.4,
              ),
              softWrap: true,
            ),
          ],
          const SizedBox(height: SeraColors.spacingSm + 2),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(SeraColors.radiusMd + 2),
              boxShadow: SeraColors.cardShadow,
              border: Border.all(
                color: SeraColors.sageGreen.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SeraColors.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (guidance.lookFor.isNotEmpty) ...[
                    Text(
                      l10n.scanGuidanceLookForLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: SeraColors.sageGreenDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...guidance.lookFor.map(
                      (item) => _LookForTile(item: item),
                    ),
                  ],
                  if (guidance.watchOut.isNotEmpty) ...[
                    const SizedBox(height: SeraColors.spacingSm),
                    Text(
                      l10n.scanGuidanceWatchOutLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: SeraColors.blushPinkDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      guidance.watchOut.map((e) => '• $e').join('\n'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.blushPinkDeep,
                        height: 1.4,
                      ),
                      softWrap: true,
                    ),
                  ],
                  if (guidance.textureTip.trim().isNotEmpty) ...[
                    const SizedBox(height: SeraColors.spacingSm),
                    Text(
                      l10n.scanGuidanceTextureLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: SeraColors.sageGreenDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      guidance.textureTip,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textBody,
                        height: 1.4,
                      ),
                      softWrap: true,
                    ),
                  ],
                  if (guidance.disclaimer.trim().isNotEmpty) ...[
                    const SizedBox(height: SeraColors.spacingSm),
                    Text(
                      guidance.disclaimer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.35,
                      ),
                      softWrap: true,
                    ),
                  ],
                  const SizedBox(height: SeraColors.spacingMd),
                  Semantics(
                    button: true,
                    label: l10n.scanGuidanceFoundOneCta,
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _openScanner(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: SeraColors.blushPinkDeep,
                          side: BorderSide(
                            color: SeraColors.blushPinkDeep.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner, size: 20),
                        label: Text(
                          l10n.scanGuidanceFoundOneCta,
                          softWrap: true,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    guidance.scanNext.trim().isNotEmpty
                        ? guidance.scanNext
                        : l10n.scanGuidanceFoundOneHint,
                    key: const Key('scan_guidance_scan_next'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                      height: 1.35,
                    ),
                    softWrap: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openScanner(BuildContext context) {
    final custom = onFoundOneScan;
    if (custom != null) {
      custom();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
  }
}

class _LookForTile extends StatefulWidget {
  const _LookForTile({required this.item});

  final GuidanceLookForItem item;

  @override
  State<_LookForTile> createState() => _LookForTileState();
}

class _LookForTileState extends State<_LookForTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final item = widget.item;
    final why = item.why.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• ',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                ),
              ),
              Expanded(
                child: Text(
                  item.ingredientType,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textBody,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                  softWrap: true,
                ),
              ),
              if (why.isNotEmpty)
                Semantics(
                  button: true,
                  label: _expanded
                      ? l10n.scanGuidanceHideWhy
                      : l10n.scanGuidanceShowWhy,
                  child: InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        _expanded
                            ? l10n.scanGuidanceHideWhy
                            : l10n.scanGuidanceShowWhy,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: SeraColors.blushPinkDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_expanded && why.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 14, top: 2),
              child: Text(
                why,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.35,
                ),
                softWrap: true,
              ),
            ),
        ],
      ),
    );
  }
}
