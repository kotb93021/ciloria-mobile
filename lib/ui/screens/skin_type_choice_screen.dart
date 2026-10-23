import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/skin_type_result.dart';
import '../theme.dart';
import 'skin_type_quiz_screen.dart';
import 'skin_type_scan_screen.dart';

/// Entry: choose questionnaire vs live visual classify.
class SkinTypeChoiceScreen extends StatelessWidget {
  const SkinTypeChoiceScreen({
    super.key,
    this.returnResultOnly = false,
    this.allowCamera = true,
  });

  /// Onboarding: return [SkinTypeResult] via pop; skip profile-update dialogs.
  final bool returnResultOnly;

  /// Camera path only when authenticated + caller allows (quota checked upstream).
  final bool allowCamera;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.skinTypeDetectTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingLg,
            SeraColors.spacingMd,
            SeraColors.spacingLg,
            SeraColors.spacingLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.skinTypeChoiceHeadline,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: SeraColors.sageGreenDeep,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 2,
              ),
              const SizedBox(height: SeraColors.spacingSm),
              Text(
                l10n.skinTypeChoiceSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: SeraColors.spacingXl),
              _ChoiceCard(
                icon: Icons.checklist_rtl_rounded,
                title: l10n.skinTypeChoiceQuiz,
                subtitle: l10n.skinTypeChoiceQuizHint,
                onTap: () async {
                  if (returnResultOnly) {
                    final result =
                        await Navigator.of(context).push<SkinTypeResult>(
                      MaterialPageRoute<SkinTypeResult>(
                        builder: (_) =>
                            const SkinTypeQuizScreen(returnResultOnly: true),
                      ),
                    );
                    if (context.mounted && result != null) {
                      Navigator.of(context).pop(result);
                    }
                    return;
                  }
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const SkinTypeQuizScreen(),
                    ),
                  );
                },
              ),
              if (allowCamera && !returnResultOnly) ...[
                const SizedBox(height: SeraColors.spacingMd),
                _ChoiceCard(
                  icon: Icons.photo_camera_outlined,
                  title: l10n.skinTypeChoiceVisual,
                  subtitle: l10n.skinTypeChoiceVisualHint,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SkinTypeScanScreen(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(SeraColors.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SeraColors.radiusLg),
            border: Border.all(
              color: SeraColors.blushPink.withValues(alpha: 0.35),
            ),
            boxShadow: SeraColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: SeraColors.blushPink.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                ),
                child: Icon(icon, color: SeraColors.blushPinkDeep, size: 28),
              ),
              const SizedBox(width: SeraColors.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: SeraColors.sageGreenDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left,
                color: SeraColors.blushPinkDeep.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
