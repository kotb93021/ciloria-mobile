import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';
import 'celebration_overlay.dart';

/// Optional post-checklist comfort check — Skip always available.
/// Returns `false` = comfortable, `true` = irritated, `null` = skipped.
Future<bool?> showSkinComfortPrompt(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SeraColors.creamDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SeraColors.radiusLg),
      ),
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SeraColors.blushPink.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.comfortPromptTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: SeraColors.sageGreenDeep,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.comfortPromptSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  // Visual only — once per answer; never for irritated.
                  insertCelebrationOverlay(
                    ctx,
                    duration: CelebrationOverlay.defaultDuration,
                    intensity: 0.85,
                    playHaptic: true,
                  );
                  Navigator.pop(ctx, false);
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: SeraColors.sageGreen,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.comfortPromptComfortable),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: SeraColors.blushPinkDeep,
                  side: BorderSide(
                    color: SeraColors.blushPinkDeep.withValues(alpha: 0.55),
                  ),
                ),
                child: Text(l10n.comfortPromptIrritated),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.comfortPromptSkip),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showComfortAck(BuildContext context, {required bool irritated}) {
  final l10n = context.l10n;
  final message =
      irritated ? l10n.comfortAckIrritated : l10n.comfortAckComfortable;
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: SeraColors.creamDark,
        title: Text(
          l10n.comfortPromptTitle,
          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: SeraColors.sageGreenDeep,
              ),
        ),
        content: Text(
          message,
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: SeraColors.textBody,
              ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: SeraColors.blushPinkDeep,
            ),
            child: Text(l10n.dialogOk),
          ),
        ],
      );
    },
  );
}
