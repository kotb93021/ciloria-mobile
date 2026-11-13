import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_context.dart';
import '../../models/chat_models.dart';
import '../../models/routine.dart';
import '../../models/scan_history_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../screens/chat_screen.dart';
import '../screens/scan_history_detail_screen.dart';
import '../screens/scan_screen.dart';
import '../theme.dart';
import 'owned_products_missing_dialog.dart';

/// Category sections + left-out note + missing chip for owned-products routine.
class OwnedProductsRoutineResultBody extends StatefulWidget {
  const OwnedProductsRoutineResultBody({
    super.key,
    required this.routine,
    this.autoShowDialog = true,
    this.onOpenChat,
    this.onOpenScanReport,
    this.onOpenProductScan,
  });

  final Routine routine;

  /// Show the combined missing/conflicts dialog once after first frame.
  final bool autoShowDialog;

  /// Test seam — defaults to pushing [ChatScreen] with prefill + owned_routine context.
  final Future<void> Function(String prefill)? onOpenChat;

  /// Test seam — defaults to pushing [ScanHistoryDetailScreen].
  final Future<void> Function(ScanHistoryItem item)? onOpenScanReport;

  /// Test seam — defaults to pushing [ScanScreen] for unscanned products.
  final Future<void> Function()? onOpenProductScan;

  @override
  State<OwnedProductsRoutineResultBody> createState() =>
      OwnedProductsRoutineResultBodyState();
}

@visibleForTesting
class OwnedProductsRoutineResultBodyState
    extends State<OwnedProductsRoutineResultBody> {
  bool _dialogShownOnce = false;
  bool _leftOutExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoShowDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _dialogShownOnce) return;
        final shouldShow = widget.routine.missing.isNotEmpty ||
            widget.routine.ingredientConflicts.isNotEmpty ||
            widget.routine.isEmptyEligible;
        if (!shouldShow) return;
        _dialogShownOnce = true;
        _openDialog();
      });
    }
  }

  String _prefillText(AppLocalizations l10n) {
    return l10n.ownedProductsChatPrefill(widget.routine.chatPrefillKey);
  }

  Future<void> _openDialog() async {
    if (!mounted) return;
    await showOwnedProductsRoutineDialog(
      context,
      routine: widget.routine,
      onAskCiloria: () => _openChat(_prefillText(context.l10n)),
      onOpenLeftOutScan: _openExcludedScan,
    );
  }

  ChatContext _routineChatContext() {
    final missing = widget.routine.missing.map((m) => m.key).toList();
    final eligible = <String>[];
    for (final group in widget.routine.categories) {
      for (final p in group.products) {
        if (p.name.trim().isNotEmpty) eligible.add(p.name);
      }
    }
    return buildOwnedRoutineChatContext(
      missingKeys: missing,
      eligibleNames: eligible,
    );
  }

  Future<void> _openChat(String prefill) async {
    final custom = widget.onOpenChat;
    if (custom != null) {
      await custom(prefill);
      return;
    }
    if (!mounted) return;
    final chatCtx = _routineChatContext();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          source: ChatSource.ownedRoutine,
          chatContext: chatCtx,
          initialComposerText: prefill,
          onOpenContextSource: () async {
            if (!context.mounted) return false;
            Navigator.of(context).pop();
            return true;
          },
        ),
      ),
    );
  }

  Future<void> _openProductScan() async {
    final custom = widget.onOpenProductScan;
    if (custom != null) {
      await custom();
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
  }

  Future<void> _openExcludedScan(int scanId) async {
    final history = context.read<ScanHistoryProvider>();
    ScanHistoryItem? item;
    for (final row in history.items) {
      if (row.scanId == scanId) {
        item = row;
        break;
      }
    }
    if (item == null) {
      final token = context.read<AuthProvider>().token;
      final languageCode =
          context.read<LanguageProvider>().locale.languageCode;
      if (token != null) {
        item = await history.fetchScanDetail(
          token: token,
          scanId: scanId,
          languageCode: languageCode,
        );
      }
    }
    final custom = widget.onOpenScanReport;
    if (item == null && custom != null) {
      // Test / offline seam: still surface the scan id.
      item = ScanHistoryItem(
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
      );
    }
    if (item == null || !mounted) return;
    if (custom != null) {
      await custom(item);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ScanHistoryDetailScreen(item: item!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final routine = widget.routine;
    final sections = routine.categoriesInDisplayOrder;
    final excluded = routine.excludedCount;
    final hasMissing = routine.missing.isNotEmpty;
    final unscannedN = routine.unscannedNames.isNotEmpty
        ? routine.unscannedNames.length
        : routine.unscannedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.ownedProductsResultHeading,
          style: theme.textTheme.titleMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
          softWrap: true,
        ),
        const SizedBox(height: SeraColors.spacingSm),
        if (routine.isEmptyEligible) ...[
          Text(
            l10n.ownedProductsEmptyEligibleBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
            softWrap: true,
          ),
          const SizedBox(height: SeraColors.spacingMd),
          if (hasMissing)
            ...routine.missing.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '• ${l10n.routineCategoryLabel(m.key)}'
                  '${m.uncertain ? ' — ${l10n.ownedProductsMissingUncertainHint}' : ''}',
                  style: theme.textTheme.bodyMedium,
                  softWrap: true,
                ),
              ),
            ),
          const SizedBox(height: SeraColors.spacingSm),
          FilledButton.icon(
            onPressed: () => _openChat(_prefillText(l10n)),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: Text(l10n.ownedProductsAskCiloria),
          ),
        ] else ...[
          for (final group in sections) ...[
            _CategorySection(group: group),
            const SizedBox(height: SeraColors.spacingMd),
          ],
          if (sections.isEmpty &&
              (routine.morningSteps.isNotEmpty ||
                  routine.nightSteps.isNotEmpty)) ...[
            // Legacy backend: no categories — keep AM/PM steps readable.
            Text(
              l10n.homeMorningRoutine,
              style: theme.textTheme.titleSmall,
            ),
            ...routine.morningSteps.map((s) => Text('• $s')),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              l10n.homeEveningRoutine,
              style: theme.textTheme.titleSmall,
            ),
            ...routine.nightSteps.map((s) => Text('• $s')),
            const SizedBox(height: SeraColors.spacingMd),
          ],
        ],
        if (unscannedN > 0) ...[
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            l10n.ownedProductsUnscannedNote(unscannedN),
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.textSecondary,
              height: 1.35,
            ),
            softWrap: true,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _openProductScan,
              icon: const Icon(Icons.document_scanner_outlined, size: 18),
              label: Text(l10n.ownedProductsUnscannedScanCta),
            ),
          ),
        ],
        if (excluded > 0) ...[
          const SizedBox(height: SeraColors.spacingSm),
          Semantics(
            button: true,
            label: l10n.ownedProductsLeftOutNote(excluded),
            child: InkWell(
              onTap: () => setState(() => _leftOutExpanded = !_leftOutExpanded),
              borderRadius: BorderRadius.circular(SeraColors.radiusSm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _leftOutExpanded
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: SeraColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        l10n.ownedProductsLeftOutNote(excluded),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SeraColors.textSecondary,
                          height: 1.35,
                        ),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_leftOutExpanded)
            ...routine.excludedIds.map(
              (id) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.ownedProductsLeftOutRow(id),
                  softWrap: true,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openExcludedScan(id),
              ),
            ),
        ],
        if (hasMissing) ...[
          const SizedBox(height: SeraColors.spacingSm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ActionChip(
              avatar: const Icon(Icons.info_outline, size: 18),
              label: Text(l10n.ownedProductsWhatsMissingChip),
              onPressed: _openDialog,
            ),
          ),
        ],
      ],
    );
  }
}

String _slotLabel(AppLocalizations l10n, String slot) {
  switch (slot.trim().toLowerCase()) {
    case 'am':
    case 'morning':
      return l10n.routineSafetySlotMorning;
    case 'pm':
    case 'evening':
    case 'night':
      return l10n.routineSafetySlotEvening;
    default:
      return slot;
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({required this.group});

  final RoutineCategoryGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      label: l10n.routineCategoryLabel(group.key),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.routineCategoryLabel(group.key),
            style: theme.textTheme.titleSmall?.copyWith(
              color: SeraColors.sageGreenDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...group.products.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textBody,
                        height: 1.35,
                      ),
                      softWrap: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Wrap(
                    spacing: 4,
                    children: [
                      for (final slot in p.when)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            _slotLabel(l10n, slot),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: SeraColors.blushPinkDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          backgroundColor: SeraColors.lightPink,
                          side: BorderSide.none,
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
