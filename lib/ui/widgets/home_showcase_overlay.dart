import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Soft coach-mark overlay that highlights home feature targets once.
///
/// Steps may optionally target a [GlobalKey]. When the key is missing or the
/// widget is not laid out yet, the tip is shown as a centered instruction
/// card (no full-screen tour pages).
class HomeShowcaseOverlay {
  HomeShowcaseOverlay._();

  /// Bumped when post-onboarding tip content expands (features + plans).
  static const prefsKey = 'home_showcase_seen_v2';

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(prefsKey) ?? false);
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefsKey, true);
  }

  static Future<void> show({
    required BuildContext context,
    required List<ShowcaseStep> steps,
  }) async {
    if (steps.isEmpty) {
      return;
    }
    if (!await shouldShow()) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    for (var i = 0; i < steps.length; i++) {
      if (!context.mounted) {
        return;
      }
      final step = steps[i];
      Rect? highlightRect;
      final key = step.key;
      if (key != null) {
        final box = key.currentContext?.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          final offset = box.localToGlobal(Offset.zero);
          highlightRect = Rect.fromLTWH(
            offset.dx - 8,
            offset.dy - 8,
            box.size.width + 16,
            box.size.height + 16,
          );
        }
      }

      final accepted = await showGeneralDialog<bool>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'showcase',
        barrierColor: Colors.black.withValues(alpha: 0.55),
        pageBuilder: (dialogContext, animation, secondary) {
          return _ShowcaseDialog(
            rect: highlightRect,
            title: step.title,
            body: step.body,
            isLast: i == steps.length - 1,
          );
        },
      );
      if (accepted == false) {
        break;
      }
    }
    await markSeen();
  }
}

class ShowcaseStep {
  const ShowcaseStep({
    this.key,
    required this.title,
    required this.body,
  });

  final GlobalKey? key;
  final String title;
  final String body;
}

class _ShowcaseDialog extends StatelessWidget {
  const _ShowcaseDialog({
    required this.rect,
    required this.title,
    required this.body,
    required this.isLast,
  });

  final Rect? rect;
  final String title;
  final String body;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.sizeOf(context);
    final l10n = context.l10n;
    final highlight = rect;
    final cardTop = highlight == null
        ? media.height * 0.28
        : (highlight.bottom + 16).clamp(24.0, media.height - 220);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          if (highlight != null)
            Positioned(
              left: highlight.left.clamp(8.0, media.width - highlight.width - 8),
              top: highlight.top.clamp(8.0, media.height - highlight.height - 8),
              child: Container(
                width: highlight.width,
                height: highlight.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: SeraColors.blushPink.withValues(alpha: 0.45),
                      blurRadius: 18,
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            top: cardTop,
            child: Container(
              constraints: BoxConstraints(maxHeight: media.height * 0.55),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: SeraColors.surfaceWhite,
                borderRadius: BorderRadius.circular(SeraColors.radiusLg),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: SeraColors.blushPinkDeep,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      body,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: SeraColors.textSecondary,
                            height: 1.4,
                          ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: SeraColors.blushPinkDeep,
                      ),
                      child:
                          Text(isLast ? l10n.showcaseGotIt : l10n.showcaseNext),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
