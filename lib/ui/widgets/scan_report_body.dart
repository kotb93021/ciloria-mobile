import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../models/scan_analysis_result.dart';
import '../../providers/profile_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../../utils/personal_note.dart';
import '../../utils/scan_copy_templates.dart';
import '../theme.dart';
import 'chat_entry_button.dart';
import 'ingredient_conflict_banner.dart';
import 'personal_note_card.dart';

/// Grey `scanNameLookupDataLine` under the verdict on name-lookup reports.
const bool kScanShowNameLookupDataLine = true;

class ScanReportBody extends StatelessWidget {
  const ScanReportBody({
    super.key,
    required this.result,
    this.footer,
    this.productLabel,
    this.skinType = '',
    this.personalSuspectHits = const [],
    this.onScanIngredientList,
  });

  final ScanAnalysisResult result;
  final Widget? footer;
  final String? productLabel;
  /// Raw profile skin_type (oily/dry/...) for personalized templates.
  final String skinType;
  /// Personal watch-list ingredients found in this product's INCI.
  final List<String> personalSuspectHits;
  /// Primary `scanPhotographIngredientsCta` on identity_only / partial / unverified.
  final VoidCallback? onScanIngredientList;

  String get _title {
    final label = productLabel?.trim() ?? '';
    if (label.isNotEmpty) return label;
    return [
      if (result.detectedBrand.trim().isNotEmpty) result.detectedBrand.trim(),
      if (result.detectedProductName.trim().isNotEmpty)
        result.detectedProductName.trim(),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
        SeraColors.spacingMd,
        SeraColors.spacingLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: result.hidesScore
            ? _unknownProductChildren(context)
            : _reportChildren(context),
      ),
    );
  }

  Widget _titleText(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      _title,
      key: const Key('scan_report_title'),
      style: theme.textTheme.titleLarge?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );
  }

  /// identity_only / partial / unverified — a message, not a report.
  List<Widget> _unknownProductChildren(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sera = context.sera;
    final l10n = context.l10n;
    final showSensitivityWarning =
        !result.isIdentityOnly && personalSuspectHits.isNotEmpty;

    return [
      if (_title.isNotEmpty) ...[
        _titleText(context),
        const SizedBox(height: SeraColors.spacingMd),
      ],
      Text(
        l10n.scanUnknownProductMessage,
        key: const Key('scan_unknown_product_message'),
        style: theme.textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurface,
          height: 1.5,
        ),
      ),
      if (showSensitivityWarning) ...[
        const SizedBox(height: SeraColors.spacingMd),
        Container(
          key: const Key('scan_unknown_sensitivity_warning'),
          padding: const EdgeInsets.all(SeraColors.spacingSm + 4),
          decoration: BoxDecoration(
            color: sera.warningRedBg,
            borderRadius: BorderRadius.circular(SeraColors.radiusMd),
            border: Border.all(color: sera.warningRedBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: sera.warningRedText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      personalSuspectHits.join(' · '),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: sera.warningRedText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.scanSensitivityFullResultCta,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: sera.warningRedText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      if (onScanIngredientList != null) ...[
        const SizedBox(height: SeraColors.spacingLg),
        FilledButton.icon(
          key: const Key('scan_ingredient_list_cta'),
          onPressed: onScanIngredientList,
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(l10n.scanPhotographIngredientsCta),
        ),
      ],
      if (footer != null) ...[
        const SizedBox(height: SeraColors.spacingSm),
        footer!,
      ],
    ];
  }

  Widget _avoidRow({
    required ThemeData theme,
    required SeraThemeExtension sera,
    required String name,
    required String detail,
    Key? rowKey,
  }) {
    return Container(
      key: rowKey,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: SeraColors.spacingSm),
      padding: const EdgeInsets.all(SeraColors.spacingSm + 2),
      decoration: BoxDecoration(
        color: sera.warningRedBg,
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: theme.textTheme.titleMedium?.copyWith(
              color: sera.warningRedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(detail, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  List<Widget> _reportChildren(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sera = context.sera;
    final l10n = context.l10n;
    final isVip = context.watch<ProfileProvider>().isVip;
    final isSafe = result.isSafe;
    final harmful = result.harmfulIngredients;
    final triggerMatches = result.personalTriggerMatches;
    final hasConflicts = result.ingredientConflicts.isNotEmpty;
    final verdict = ScanCopyTemplates.verdictText(
      l10n,
      result,
      skinType: skinType,
    );
    final naturalTip = ScanCopyTemplates.naturalTip(
      l10n,
      result,
      skinType: skinType,
    );

    return [
      if (_title.isNotEmpty) ...[
        _titleText(context),
        const SizedBox(height: SeraColors.spacingSm),
      ],
      Container(
        key: const Key('scan_verdict_card'),
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        decoration: BoxDecoration(
          color: isSafe ? sera.safeGreenBg : sera.warningRedBg,
          borderRadius: BorderRadius.circular(SeraColors.radiusMd),
          border: Border.all(
            color: isSafe ? sera.safeGreenBorder : sera.warningRedBorder,
          ),
        ),
        child: Column(
          children: [
            Text(
              isSafe ? l10n.scanVerdictSafe : l10n.scanVerdictUnsafe,
              style: theme.textTheme.titleLarge?.copyWith(
                color: isSafe ? sera.safeGreen : sera.warningRedText,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              l10n.scanSafetyScore(result.safetyScore),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isSafe ? sera.safeGreen : sera.warningRedText,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: SeraColors.spacingMd),
      ScanReportSectionCard(
        key: const Key('scan_ciloria_verdict_card'),
        title: l10n.scanCiloriaVerdictTitle,
        icon: Icons.fact_check_outlined,
        child: Text(
          verdict,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      if (kScanShowNameLookupDataLine && result.ingredientsFromLookup) ...[
        const SizedBox(height: 6),
        Text(
          l10n.scanNameLookupDataLine,
          key: const Key('scan_name_lookup_data_line'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: SeraColors.textSecondary,
          ),
        ),
      ],
      const SizedBox(height: SeraColors.spacingSm + 2),
      if (harmful.isNotEmpty || triggerMatches.isNotEmpty)
        ScanReportSectionCard(
          key: const Key('scan_avoid_card'),
          title: l10n.scanAvoidTitle,
          icon: Icons.warning_amber_rounded,
          child: Column(
            children: [
              for (final item in harmful)
                _avoidRow(
                  theme: theme,
                  sera: sera,
                  name: item.name,
                  // PROMPT 55A: a flagged ingredient she told us bothers her
                  // skin is explained in her own terms.
                  detail: triggerMatches.any((m) => m.matchesName(item.name))
                      ? l10n.scanPersonalTriggerMatch(item.name)
                      : item.reason,
                  rowKey: triggerMatches.any((m) => m.matchesName(item.name))
                      ? const Key('scan_personal_trigger_row')
                      : null,
                ),
              // Matches the server did not also list as harmful.
              for (final match in triggerMatches)
                if (!harmful.any((h) => match.matchesName(h.name)))
                  _avoidRow(
                    theme: theme,
                    sera: sera,
                    name: match.ingredient,
                    detail: l10n.scanPersonalTriggerMatch(match.ingredient),
                    rowKey: const Key('scan_personal_trigger_row'),
                  ),
            ],
          ),
        )
      else
        ScanReportSectionCard(
          key: const Key('scan_avoid_card'),
          title: l10n.scanHarmfulTitle,
          icon: Icons.verified_outlined,
          child: Text(
            l10n.scanNoHarmful,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      if (hasConflicts) ...[
        const SizedBox(height: SeraColors.spacingMd),
        IngredientConflictBannerList(conflicts: result.ingredientConflicts),
      ] else if (!isVip) ...[
        const SizedBox(height: SeraColors.spacingMd),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: IngredientConflictVipBadge(),
        ),
      ],
      if (personalSuspectHits.isNotEmpty) ...[
        const SizedBox(height: SeraColors.spacingMd),
        _PersonalSuspectCard(names: personalSuspectHits),
      ],
      // PROMPT 55B — one personal note replaces the old guidance card; the
      // legacy `guidance` fields stay parsed but are not rendered here.
      const SizedBox(height: SeraColors.spacingMd),
      PersonalNoteCard(
        key: const Key('scan_personal_note_card'),
        note: personalNoteFor(result, l10n),
      ),
      if (naturalTip.trim().isNotEmpty) ...[
        const SizedBox(height: SeraColors.spacingMd),
        _NaturalTipCard(
          key: const Key('scan_natural_tip_card'),
          tip: naturalTip,
        ),
      ],
      const SizedBox(height: SeraColors.spacingSm),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: ChatEntryButton(
          source: ChatSource.productScan,
          contextId: result.scanId > 0 ? result.scanId : null,
          chatContext: buildProductScanChatContext(
            scanId: result.scanId,
            productName:
                (productLabel ?? result.detectedProductName).trim(),
          ),
          onOpenContextSource: () async {
            if (!context.mounted) return false;
            Navigator.of(context).pop();
            return true;
          },
          label: l10n.chatAskAboutProduct,
          compact: true,
        ),
      ),
      if (footer != null) ...[
        const SizedBox(height: SeraColors.spacingMd),
        footer!,
      ],
    ];
  }
}

class _PersonalSuspectCard extends StatelessWidget {
  const _PersonalSuspectCard({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.blushPinkLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.primaryPink.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.visibility_outlined,
            size: 20,
            color: SeraColors.blushPinkDeep,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.personalSuspectScanHit(names.join(' · ')),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textBody,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NaturalTipCard extends StatelessWidget {
  const _NaturalTipCard({super.key, required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [SeraColors.cream, SeraColors.sageGreenLight],
        ),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(color: SeraColors.sageGreen.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: SeraColors.sageGreenDeep.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: SeraColors.sageGreen.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text('🌿', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: SeraColors.spacingSm),
              Expanded(
                child: Text(
                  l10n.scanNaturalTipTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: SeraColors.sageGreenDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SeraColors.spacingSm + 2),
          Text(
            tip,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class ScanReportSectionCard extends StatelessWidget {
  const ScanReportSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        boxShadow: SeraColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colorScheme.secondary, size: 22),
              const SizedBox(width: SeraColors.spacingSm),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SeraColors.spacingSm + 2),
          child,
        ],
      ),
    );
  }
}
