import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../models/scan_analysis_result.dart';
import '../../providers/profile_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../../utils/scan_copy_templates.dart';
import '../theme.dart';
import 'chat_entry_button.dart';
import 'ingredient_conflict_banner.dart';
import 'scan_guidance_card.dart';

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
  /// Primary CTA on identity_only / partial / unverified results.
  final VoidCallback? onScanIngredientList;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sera = context.sera;
    final l10n = context.l10n;
    final isVip = context.watch<ProfileProvider>().isVip;
    final isSafe = result.isSafe;
    final harmful = result.harmfulIngredients;
    final hasConflicts = result.ingredientConflicts.isNotEmpty;
    final verdict = ScanCopyTemplates.pharmacistVerdict(
      l10n,
      result,
      skinType: skinType,
    );
    final naturalTip = ScanCopyTemplates.naturalTip(
      l10n,
      result,
      skinType: skinType,
    );
    final safetyScore = result.safetyScore;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
        SeraColors.spacingMd,
        SeraColors.spacingLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (productLabel != null && productLabel!.isNotEmpty) ...[
            Text(
              productLabel!,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
          ],
          if (result.detectedProductName.trim().isNotEmpty &&
              (productLabel == null || productLabel!.isEmpty)) ...[
            Text(
              [
                if (result.detectedBrand.trim().isNotEmpty)
                  result.detectedBrand.trim(),
                result.detectedProductName.trim(),
              ].join(' · '),
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
          ],
          if (result.isIdentityOnly ||
              result.ingredientsPartial ||
              result.isUnverified ||
              result.ingredientsFromLookup) ...[
            Text(
              result.lookupNotice.trim().isNotEmpty
                  ? result.lookupNotice.trim()
                  : (result.isIdentityOnly
                      ? l10n.scanIdentityOnlyNotice
                      : result.isUnverified
                          ? l10n.scanUnverifiedNotice
                          : result.ingredientsPartial
                              ? l10n.scanPartialListNotice
                              : l10n.scanIngredientsSourceNote(
                                  result.ingredientsSourceLabel,
                                )),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            if (result.hidesScore && onScanIngredientList != null) ...[
              FilledButton.icon(
                key: const Key('scan_ingredient_list_cta'),
                onPressed: onScanIngredientList,
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(l10n.scanNameLookupExactCta),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.scanIngredientListTip,
                key: const Key('scan_ingredient_list_tip'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ] else
              Text(
                l10n.scanNameLookupExactCta,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: SeraColors.spacingSm),
          ],
          if (result.hidesScore) ...[
            Container(
              padding: const EdgeInsets.all(SeraColors.spacingMd),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Text(
                l10n.scanNoScoreYetTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ] else ...[
            Container(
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
                    l10n.scanSafetyScore(safetyScore),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSafe ? sera.safeGreen : sera.warningRedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (result.foundIngredients.isNotEmpty) ...[
            const SizedBox(height: SeraColors.spacingMd),
            ScanReportSectionCard(
              title: result.isUnverified
                  ? l10n.scanUnverifiedIngredientsTitle
                  : l10n.scanFoundIngredientsTitle,
              icon: Icons.list_alt_outlined,
              child: Text(
                result.foundIngredients.join(', '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (hasConflicts) ...[
            const SizedBox(height: SeraColors.spacingMd),
            IngredientConflictBannerList(conflicts: result.ingredientConflicts),
          ] else if (!isVip && !result.hidesScore) ...[
            const SizedBox(height: SeraColors.spacingMd),
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: IngredientConflictVipBadge(),
            ),
          ],
          if (personalSuspectHits.isNotEmpty) ...[
            const SizedBox(height: SeraColors.spacingMd),
            Container(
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
                      l10n.personalSuspectScanHit(
                        personalSuspectHits.join(' · '),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textBody,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!result.hidesScore) ...[
            const SizedBox(height: SeraColors.spacingMd),
            ScanReportSectionCard(
              title: l10n.scanPharmacistTitle,
              icon: Icons.medical_information_outlined,
              child: Text(
                verdict,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          if (!result.hidesScore && harmful.isNotEmpty) ...[
            const SizedBox(height: SeraColors.spacingSm + 2),
            ScanReportSectionCard(
              title: l10n.scanAvoidTitle,
              icon: Icons.warning_amber_rounded,
              child: Column(
                children: harmful.map((item) {
                  return Container(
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
                          item.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: sera.warningRedText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(item.reason, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ] else if (!result.hidesScore) ...[
            const SizedBox(height: SeraColors.spacingSm + 2),
            ScanReportSectionCard(
              title: l10n.scanHarmfulTitle,
              icon: Icons.verified_outlined,
              child: Text(
                l10n.scanNoHarmful,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          // PROMPT 39: always show what-to-look-for (generic if missing).
          ScanGuidanceCard(
            guidance: (result.guidance != null && result.guidance!.hasContent)
                ? result.guidance!
                : ScanGuidance.generic(l10n),
          ),
          if (!result.hidesScore && naturalTip.trim().isNotEmpty) ...[
            const SizedBox(height: SeraColors.spacingMd),
            _NaturalTipCard(tip: naturalTip),
          ],
          const SizedBox(height: SeraColors.spacingSm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChatEntryButton(
              source: ChatSource.productScan,
              contextId: result.scanId > 0 ? result.scanId : null,
              chatContext: buildProductScanChatContext(
                scanId: result.scanId,
                productName: (productLabel ?? result.detectedProductName)
                    .trim(),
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
        ],
      ),
    );
  }
}

class _NaturalTipCard extends StatelessWidget {
  const _NaturalTipCard({required this.tip});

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
