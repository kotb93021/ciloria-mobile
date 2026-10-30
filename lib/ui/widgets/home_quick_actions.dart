import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/subscription_tier.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';

/// One primary home entry: icon + always-visible label, single tap/semantics.
class HomeQuickAction extends StatelessWidget {
  const HomeQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.showLockBadge = false,
    this.actionKey,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showLockBadge;
  final Key? actionKey;

  static const double minTapHeight = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: actionKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minTapHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        icon,
                        color: SeraColors.blushPinkDeep,
                        size: 26,
                      ),
                      if (showLockBadge)
                        PositionedDirectional(
                          end: -6,
                          top: -4,
                          child: Icon(
                            Icons.lock_rounded,
                            size: 12,
                            color: SeraColors.vipGold,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: SeraColors.blushPinkDeep,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Home top feature entries with always-visible labels (PROMPT 33).
///
/// Uses a 3+2 two-row grid on narrow widths so 5 items fit at 320px without
/// horizontal scrolling; wider layouts keep the same grid for consistency.
class HomeQuickActionsBar extends StatelessWidget {
  const HomeQuickActionsBar({
    super.key,
    required this.onScan,
    required this.onFaceScan,
    required this.onSkinType,
    required this.onChat,
    required this.onProfile,
    this.scanKey,
    this.faceKey,
    this.profileKey,
  });

  final VoidCallback onScan;
  final VoidCallback onFaceScan;
  final VoidCallback onSkinType;
  final VoidCallback onChat;
  final VoidCallback onProfile;
  final Key? scanKey;
  final Key? faceKey;
  final Key? profileKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isFree = context.watch<ProfileProvider>().subscriptionTier ==
        SubscriptionTier.free;

    final items = <Widget>[
      HomeQuickAction(
        actionKey: scanKey,
        icon: Icons.document_scanner_outlined,
        label: l10n.homeQuickScanLabel,
        onTap: onScan,
      ),
      HomeQuickAction(
        actionKey: faceKey,
        icon: Icons.face_retouching_natural,
        label: l10n.homeQuickFaceLabel,
        onTap: onFaceScan,
      ),
      HomeQuickAction(
        icon: Icons.water_drop_outlined,
        label: l10n.homeQuickSkinLabel,
        onTap: onSkinType,
      ),
      HomeQuickAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.homeQuickChatLabel,
        onTap: onChat,
        showLockBadge: isFree,
      ),
      HomeQuickAction(
        actionKey: profileKey,
        icon: Icons.person_outline_rounded,
        label: l10n.homeQuickProfileLabel,
        onTap: onProfile,
      ),
    ];

    // Evenly spaced two-row grid: 3 on top, 2 centered below.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingSm,
        SeraColors.spacingSm,
        SeraColors.spacingSm,
        SeraColors.spacingSm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final w in items.take(3))
                Expanded(child: w),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Spacer(),
              Expanded(flex: 2, child: items[3]),
              Expanded(flex: 2, child: items[4]),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}
