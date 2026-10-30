import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../models/ingredient_conflict.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/routine_safety_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../../utils/clinic_maps_launcher.dart';
import '../theme.dart';
import '../widgets/chat_entry_button.dart';
import '../widgets/feature_gate_widget.dart';
import '../widgets/irritated_now_sheet.dart';
import '../widgets/irritation_notice_card.dart';

/// Hub: usage tips (conflicts) + irritation detective + clinic finder.
class RoutineSafetyScreen extends StatefulWidget {
  const RoutineSafetyScreen({super.key});

  @override
  State<RoutineSafetyScreen> createState() => _RoutineSafetyScreenState();
}

class _RoutineSafetyScreenState extends State<RoutineSafetyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh({bool force = false}) async {
    final auth = context.read<AuthProvider>();
    final routine = context.read<RoutineProvider>();
    final history = context.read<ScanHistoryProvider>();
    final safety = context.read<RoutineSafetyProvider>();
    final profile = context.read<ProfileProvider>();
    final lang = context.read<LanguageProvider>().locale.languageCode;
    final r = routine.routine;
    await safety.bindUser(auth.userId);
    await safety.syncMapsAndTips(
      token: auth.token,
      morningSteps: r?.morningStepsBrief ?? const [],
      eveningSteps: r?.nightStepsBrief ?? const [],
      shelfProducts: routine.productsList,
      scanHistory: history.items,
      languageCode: lang,
      forceNetwork: force,
      isVipClientHint: profile.isVip,
    );
  }

  Future<void> _openClinic() async {
    final l10n = context.l10n;
    final ok = await openDermatologyClinicMaps(l10n: l10n);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.routineSafetyClinicOpenFailed)),
      );
    }
  }

  Future<void> _onIrritatedNow() async {
    final irritation = context.read<IrritationProvider>();
    await irritation.recordManualIrritation();
    if (!mounted) {
      return;
    }
    await showIrritatedNowGuidanceSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final safety = context.watch<RoutineSafetyProvider>();
    final irritation = context.watch<IrritationProvider>();
    final profile = context.watch<ProfileProvider>();
    final isVip = profile.isVip || safety.result.isVip;
    final tipCount = safety.result.actionableTipCount;

    return Scaffold(
      backgroundColor: SeraColors.cream,
      appBar: AppBar(
        title: Text(l10n.routineSafetyTitle),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(force: true),
        child: ListView(
          padding: const EdgeInsets.all(SeraColors.spacingMd),
          children: [
            Text(
              l10n.routineSafetyUsageTipsSection,
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.blushPinkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            if (safety.result.totalConsidered > 0) ...[
              Text(
                l10n.routineSafetyCoverageLine(
                  safety.result.checkedCount,
                  safety.result.totalConsidered,
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                  height: 1.4,
                ),
              ),
              if (safety.result.skippedCount > 0) ...[
                const SizedBox(height: 8),
                for (final name in safety.result.skippedNames)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $name — ${l10n.routineSafetySkippedScanHint}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: SeraColors.spacingSm),
            ],
            if (safety.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (safety.checkedCount < 2)
              _MutedCard(text: l10n.routineSafetyNeedProducts)
            else if (tipCount == 0 &&
                safety.result.conflicts.every((c) => c.alreadySeparated) &&
                safety.result.conflictsBasic.isEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MutedCard(text: l10n.routineSafetyUsageTipsEmpty),
                  ...safety.result.conflicts
                      .where((c) => c.alreadySeparated)
                      .map((c) => _VipTipCard(conflict: c)),
                ],
              )
            else ...[
              if (isVip)
                for (final c in safety.result.conflicts) _VipTipCard(conflict: c)
              else
                for (final c in safety.result.conflictsBasic)
                  _BasicTipCard(tip: c),
            ],
            if (safety.error != null) ...[
              const SizedBox(height: SeraColors.spacingSm),
              Text(
                l10n.routineSafetyTipsLoadError,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SeraColors.warningAmberText,
                ),
              ),
            ],
            const SizedBox(height: SeraColors.spacingLg),
            Text(
              l10n.routineSafetyIrritationSection,
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.blushPinkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            if (irritation.topFinding != null) ...[
              IrritationNoticeCard(finding: irritation.topFinding!),
              if (safety.tipMentionsFinding(irritation.topFinding)) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.routineSafetyIrritationTipLink,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SeraColors.warningAmberText,
                    height: 1.4,
                  ),
                ),
              ],
            ] else
              _MutedCard(text: l10n.routineSafetyIrritationNeutral),
            const SizedBox(height: SeraColors.spacingMd),
            FilledButton(
              onPressed: _onIrritatedNow,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(l10n.routineSafetyIrritatedNowCta),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ChatEntryButton(
                source: ChatSource.safetyHub,
                chatContext: buildSafetyHubChatContext(
                  status: safety.chipState(
                    hasIrritationFinding: irritation.topFinding != null,
                  ),
                  suspectNames: irritation.suspectIngredients,
                  coverageChecked: safety.result.checkedCount,
                  coverageTotal: safety.result.totalConsidered,
                ),
                onOpenContextSource: () async {
                  if (!context.mounted) return false;
                  Navigator.of(context).pop();
                  return true;
                },
                label: l10n.chatAskAboutSafetyHub,
                compact: true,
              ),
            ),
            const SizedBox(height: SeraColors.spacingLg),
            OutlinedButton.icon(
              onPressed: _openClinic,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.local_hospital_outlined),
              label: Text(l10n.routineSafetyFindClinicCta),
            ),
            const SizedBox(height: SeraColors.spacingLg),
          ],
        ),
      ),
    );
  }
}

class _MutedCard extends StatelessWidget {
  const _MutedCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.creamDark,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.textSecondary.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: SeraColors.textBody,
          height: 1.45,
        ),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({required this.label, required this.am});

  final String label;
  final bool am;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = am ? SeraColors.morningAccent : SeraColors.nightAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: SeraColors.textBody,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

List<Widget> _slotChipsFor(
  BuildContext context, {
  required String slotA,
  required String slotB,
  required String productA,
  required String productB,
}) {
  final l10n = context.l10n;
  final chips = <Widget>[];
  void maybeAdd(String slot, String name) {
    final s = slot.toLowerCase();
    if (s == 'am' || s == 'morning') {
      chips.add(_SlotChip(label: '${l10n.routineSafetySlotMorning}: $name', am: true));
    } else if (s == 'pm' || s == 'evening' || s == 'night') {
      chips.add(
        _SlotChip(label: '${l10n.routineSafetySlotEvening}: $name', am: false),
      );
    }
  }

  maybeAdd(slotA, productA);
  maybeAdd(slotB, productB);
  if (chips.isEmpty) {
    chips.add(_SlotChip(label: productA, am: true));
    if (productB != productA) {
      chips.add(_SlotChip(label: productB, am: false));
    }
  }
  return chips;
}

class _BasicTipCard extends StatelessWidget {
  const _BasicTipCard({required this.tip});

  final IngredientConflictBasic tip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.only(bottom: SeraColors.spacingSm),
      padding: const EdgeInsets.all(SeraColors.spacingSm + 4),
      decoration: BoxDecoration(
        color: SeraColors.warningAmberBg,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(color: SeraColors.warningAmberBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _slotChipsFor(
              context,
              slotA: tip.slotA,
              slotB: tip.slotB,
              productA: tip.productA,
              productB: tip.productB,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tip.basicMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textBody,
              height: 1.4,
            ),
          ),
          if (tip.footer.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              tip.footer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => FeatureGateWidget.showUpgradeSheet(
                context,
                requiredTier: SubscriptionTier.vip,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Ink(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: SeraColors.vipGoldSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: SeraColors.vipGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.workspace_premium_outlined,
                        size: 18,
                        color: SeraColors.vipGoldDeep,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.routineSafetyVipUnlockDetail,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: SeraColors.vipGoldDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VipTipCard extends StatelessWidget {
  const _VipTipCard({required this.conflict});

  final IngredientConflict conflict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: SeraColors.spacingSm),
      padding: const EdgeInsets.all(SeraColors.spacingSm + 4),
      decoration: BoxDecoration(
        color: conflict.alreadySeparated
            ? SeraColors.safeGreenBg
            : SeraColors.warningAmberBg,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: conflict.alreadySeparated
              ? SeraColors.safeGreenBorder
              : SeraColors.warningAmberBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _slotChipsFor(
              context,
              slotA: conflict.slotA,
              slotB: conflict.slotB,
              productA: conflict.productA,
              productB: conflict.productB,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            conflict.message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textBody,
              height: 1.4,
            ),
          ),
          if (conflict.amItem.trim().isNotEmpty &&
              conflict.pmItem.trim().isNotEmpty &&
              !conflict.alreadySeparated) ...[
            const SizedBox(height: 6),
            Text(
              '${conflict.amItem} → ${conflict.pmItem}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.warningAmberText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (conflict.footer.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              conflict.footer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
