import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/routine.dart';
import '../theme.dart';
import 'ingredient_conflict_banner.dart';

/// One combined AlertDialog for conflicts + missing items (never stacked).
Future<void> showOwnedProductsRoutineDialog(
  BuildContext context, {
  required Routine routine,
  required Future<void> Function() onAskCiloria,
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
  });

  final Routine routine;
  final VoidCallback onAskCiloria;
  final VoidCallback onClose;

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
    final soft = missing.any((m) => m.uncertain);
    if (soft) {
      return l10n.ownedProductsMissingSummaryUncertain(labels);
    }
    return l10n.ownedProductsMissingSummary(labels);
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
                                    (item.uncertain
                                        ? ' (${l10n.ownedProductsMissingUncertainHint})'
                                        : ''),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: SeraColors.sageGreenDeep,
                                ),
                                softWrap: true,
                              ),
                              if (item.reasonShort.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    item.reasonShort,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: SeraColors.textSecondary,
                                      height: 1.35,
                                    ),
                                    softWrap: true,
                                  ),
                                ),
                              if (item.guidance != null &&
                                  item.guidance!.lookFor.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  l10n.scanGuidanceLookForLabel,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: SeraColors.sageGreenDeep,
                                  ),
                                ),
                                ...item.guidance!.lookFor.map(
                                  (row) => Text(
                                    '• ${row.ingredientType}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      height: 1.35,
                                    ),
                                    softWrap: true,
                                  ),
                                ),
                              ],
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
