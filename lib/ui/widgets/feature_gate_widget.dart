import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/subscription_tier.dart';
import '../../providers/profile_provider.dart';
import '../screens/subscription_screen.dart';
import '../theme.dart';

/// Wraps a feature entry point. Shows a lock affordance when the user's tier
/// is below [requiredTier], and opens an upgrade sheet on tap.
class FeatureGateWidget extends StatelessWidget {
  const FeatureGateWidget({
    super.key,
    required this.requiredTier,
    required this.child,
    this.lockedFallback,
    this.onAllowed,
    this.showLockBadge = true,
  });

  final SubscriptionTier requiredTier;
  final Widget child;
  final Widget? lockedFallback;
  final VoidCallback? onAllowed;
  final bool showLockBadge;

  static bool tierAllows(SubscriptionTier current, SubscriptionTier required) {
    const rank = {
      SubscriptionTier.free: 0,
      SubscriptionTier.standard: 1,
      SubscriptionTier.vip: 2,
    };
    return (rank[current] ?? 0) >= (rank[required] ?? 0);
  }

  /// Shows the upgrade paywall sheet and returns whether the user actually
  /// completed an upgrade (payment success or promo redeemed).
  ///
  /// IMPORTANT: this future does NOT resolve as soon as the bottom sheet is
  /// dismissed. It awaits the full [SubscriptionScreen] push/pop cycle
  /// first, THEN closes the sheet with that result. Previously the sheet
  /// was popped immediately on tap (before the paywall screen even
  /// finished), which made every caller's `mounted`/access re-check race
  /// against a screen that hadn't been shown yet — and any subsequent
  /// `maybePop()` would incorrectly close the freshly-opened paywall
  /// instead of the original screen.
  static Future<bool> showUpgradeSheet(
    BuildContext context, {
    required SubscriptionTier requiredTier,
  }) async {
    final l10n = context.l10n;
    final planName = l10n.subscriptionTierLabel(requiredTier.name);

    final result = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: SeraColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_rounded,
                size: 36,
                color: SeraColors.vipGold,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.featureLockedTitle(planName),
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  color: SeraColors.blushPinkDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.featureLockedBody(planName),
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  // Await the paywall screen fully before popping the
                  // sheet — this is what makes `showUpgradeSheet`'s own
                  // future only resolve once the user is actually done
                  // with the upgrade flow.
                  final upgraded = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  );
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop(upgraded ?? false);
                  }
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: SeraColors.blushPinkDeep,
                ),
                child: Text(l10n.featureLockedUpgradeCta),
              ),
            ],
          ),
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<ProfileProvider>().subscriptionTier;
    final allowed = tierAllows(current, requiredTier);

    if (allowed) {
      if (onAllowed == null) {
        return child;
      }
      return GestureDetector(
        onTap: onAllowed,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
    }

    if (lockedFallback != null) {
      return GestureDetector(
        onTap: () => showUpgradeSheet(context, requiredTier: requiredTier),
        behavior: HitTestBehavior.opaque,
        child: lockedFallback,
      );
    }

    return GestureDetector(
      onTap: () => showUpgradeSheet(context, requiredTier: requiredTier),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Opacity(opacity: 0.55, child: IgnorePointer(child: child)),
          if (showLockBadge)
            const Positioned(
              top: -2,
              right: -2,
              child: Icon(
                Icons.lock_rounded,
                size: 16,
                color: SeraColors.vipGoldDeep,
              ),
            ),
        ],
      ),
    );
  }
}
