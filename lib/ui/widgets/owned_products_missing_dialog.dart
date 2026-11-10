import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/routine.dart';
import '../../models/scan_analysis_result.dart';
import '../../models/scan_history_item.dart';
import '../theme.dart';
import 'ingredient_conflict_banner.dart';

/// One combined AlertDialog for conflicts + missing items (never stacked).
Future<void> showOwnedProductsRoutineDialog(
  BuildContext context, {
  required Routine routine,
  required Future<void> Function() onAskCiloria,
  Future<void> Function(int scanId)? onOpenLeftOutScan,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return OwnedProductsRoutineDialog(
        routine: routine,
        onAskCiloria: () async {
          Navigator.of(dialogContext).pop();
          await onAskCiloria();
        },
        onClose: () => Navigator.of(dialogContext).pop(),
        onOpenLeftOutScan: onOpenLeftOutScan,
      );
    },
  );
}

class OwnedProductsRoutineDialog extends StatefulWidget {
  const OwnedProductsRoutineDialog({
    super.key,
    required this.routine,
    required this.onAskCiloria,
    required this.onClose,
    this.onOpenLeftOutScan,
    this.onOpenScanReport,
  });

  final Routine routine;
  final VoidCallback onAskCiloria;
  final VoidCallback onClose;

  /// Prefer this when opening a left-out product's scan by id.
  final Future<void> Function(int scanId)? onOpenLeftOutScan;

  /// Test seam: receives a stub [ScanHistoryItem] when [onOpenLeftOutScan] is null.
  final Future<void> Function(ScanHistoryItem item)? onOpenScanReport;

  @override
  State<OwnedProductsRoutineDialog> createState() =>
      _OwnedProductsRoutineDialogState();
}

class _OwnedProductsRoutineDialogState
    extends State<OwnedProductsRoutineDialog> {
  bool _expanded = false;

  String _summary(AppLocalizations l10n) {
    final missing = widget.routine.missing;
    if (missing.isEmpty) {
      if (widget.routine.ingredientConflicts.isNotEmpty) {
        return l10n.ownedProductsConflictsSummary;
      }
      return l10n.ownedProductsMissingBody;
    }
    final labels = missing
        .map((m) => l10n.routineCategoryLabel(m.key))
        .take(3)
        .join(', ');
    final soft = missing.any(
      (m) => m.uncertain || m.reasonCode == 'maybe_unknown',
    );
    if (soft) {
      return l10n.ownedProductsMissingSummaryUncertain(labels);
    }
    return l10n.ownedProductsMissingSummary(labels);
  }

  String _reasonText(AppLocalizations l10n, RoutineMissingCategory item) {
    final label = l10n.routineCategoryLabel(item.key);
    final coded = l10n.ownedProductsMissingReason(item.reasonCode, label);
    if (coded.trim().isNotEmpty) {
      return coded;
    }
    return item.reasonShort.trim();
  }

  Future<void> _openLeftOut(int scanId) async {
    final byId = widget.onOpenLeftOutScan;
    if (byId != null) {
      await byId(scanId);
      return;
    }
    final byItem = widget.onOpenScanReport;
    if (byItem != null) {
      await byItem(
        ScanHistoryItem(
          scanId: scanId,
          productLabel: 'Scan #$scanId',
          ingredientsText: '',
          skinType: '',
          compatibilityScore: 0,
          safetyScore: 0,
          skinTypeCompatibility: false,
          harmfulIngredients: const [],
          medicalVerdict: '',
          recommendedAlternatives: const [],
          scanDate: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final conflicts = widget.routine.ingredientConflicts;
    final missing = widget.routine.missing;
    final hasConflicts = conflicts.isNotEmpty;
    final hasMissing = missing.isNotEmpty;

    return AlertDialog(
      title: Text(
        hasMissing
            ? l10n.ownedProductsMissingTitle
            : l10n.conflictCheckerTitle,
        softWrap: true,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasConflicts) ...[
                Text(
                  l10n.ownedProductsConflictsSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.blushPinkDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                IngredientConflictBannerList(conflicts: conflicts),
                if (hasMissing) const SizedBox(height: SeraColors.spacingMd),
              ],
              if (hasMissing) ...[
                Text(
                  _summary(l10n),
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  softWrap: true,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded
                          ? l10n.ownedProductsShowLess
                          : l10n.ownedProductsShowMore,
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in missing) ...[
                              const SizedBox(height: 8),
                              Text(
                                l10n.routineCategoryLabel(item.key) +
                                    (item.uncertain ||
                                            item.reasonCode == 'maybe_unknown'
                                        ? ' (${l10n.ownedProductsMissingUncertainHint})'
                                        : ''),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: SeraColors.sageGreenDeep,
                                ),
                                softWrap: true,
                              ),
                              Builder(
                                builder: (_) {
                                  final reason = _reasonText(l10n, item);
                                  if (reason.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      reason,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: SeraColors.textSecondary,
                                        height: 1.35,
                                      ),
                                      softWrap: true,
                                    ),
                                  );
                                },
                              ),
                              if (item.reasonCode == 'left_out_by_scan')
                                for (final scanId in item.leftOutIds)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    title: Text(
                                      l10n.ownedProductsLeftOutRow(scanId),
                                      softWrap: true,
                                    ),
                                    trailing:
                                        const Icon(Icons.chevron_right),
                                    onTap: () => _openLeftOut(scanId),
                                  ),
                              Builder(
                                builder: (_) {
                                  // PROMPT 46 C3 — generic fallback when absent.
                                  final guidance = (item.guidance != null &&
                                          item.guidance!.hasContent)
                                      ? item.guidance!
                                      : ScanGuidance.generic(l10n);
                                  if (guidance.lookFor.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        l10n.scanGuidanceLookForLabel,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: SeraColors.sageGreenDeep,
                                        ),
                                      ),
                                      ...guidance.lookFor.map(
                                        (row) => Text(
                                          '• ${row.ingredientType}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            height: 1.35,
                                          ),
                                          softWrap: true,
                                        ),
                                      ),
                                      if (guidance.scanNext
                                          .trim()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          guidance.scanNext,
                                          key: const Key(
                                            'missing_guidance_scan_next',
                                          ),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: SeraColors.textSecondary,
                                            height: 1.35,
                                          ),
                                          softWrap: true,
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: widget.onClose,
          child: Text(l10n.dialogOk),
        ),
        if (hasMissing)
          FilledButton(
            onPressed: widget.onAskCiloria,
            child: Text(l10n.ownedProductsAskCiloria),
          ),
      ],
    );
  }
}
