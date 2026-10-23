import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/api_service.dart';
import '../models/subscription_tier.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../ui/screens/subscription_screen.dart';
import '../ui/widgets/feature_gate_widget.dart';

bool isFeatureLockError(Object error) {
  if (error is! ApiException) {
    return false;
  }
  final code = (error.featureCode ?? error.message).toUpperCase();
  return error.statusCode == 403 &&
      (code.contains('FEATURE_LOCKED_UPGRADE_REQUIRED') ||
          code.contains('FEATURE_LIMIT_REACHED'));
}

SubscriptionTier requiredTierFromError(ApiException error) {
  final raw = (error.requiredTier ?? '').toLowerCase();
  return SubscriptionTier.fromStorage(raw);
}

/// Opens paywall when API returns a feature-lock 403.
Future<void> handleFeatureLockError(
  BuildContext context,
  ApiException error,
) async {
  if (!context.mounted) {
    return;
  }
  final required = requiredTierFromError(error);
  await FeatureGateWidget.showUpgradeSheet(
    context,
    requiredTier: required == SubscriptionTier.free
        ? SubscriptionTier.standard
        : required,
  );
}

/// Returns true when the user can use scan (free quota or paid).
Future<bool> ensurePremiumAccess(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final profile = context.read<ProfileProvider>();
  final userId = auth.userId;

  await profile.loadSubscription(userId);
  if (!context.mounted) {
    return false;
  }

  if (profile.canAccessProductScan) {
    return true;
  }

  // Awaits the ENTIRE paywall flow (including the pushed SubscriptionScreen)
  // before continuing — see showUpgradeSheet's doc comment. Without this,
  // the sheet used to resolve before the payment screen even opened, so the
  // caller's subsequent access re-check (and any maybePop()) would race
  // against — and incorrectly dismiss — the just-opened paywall.
  final upgraded = await FeatureGateWidget.showUpgradeSheet(
    context,
    requiredTier: SubscriptionTier.standard,
  );
  if (!context.mounted) {
    return false;
  }

  await profile.loadSubscription(userId);
  return upgraded || profile.canAccessProductScan;
}

/// Standard+ gate (face scan, shelf routine from owned products, etc.).
Future<bool> ensureStandardAccess(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final profile = context.read<ProfileProvider>();
  final userId = auth.userId;

  await profile.loadSubscription(userId);
  if (!context.mounted) {
    return false;
  }

  if (profile.isStandardOrHigher) {
    return true;
  }

  final upgraded = await FeatureGateWidget.showUpgradeSheet(
    context,
    requiredTier: SubscriptionTier.standard,
  );
  if (!context.mounted) {
    return false;
  }

  await profile.loadSubscription(userId);
  return upgraded || profile.isStandardOrHigher;
}

/// Returns true only for an active Ciloria VIP subscription.
Future<bool> ensureVipAccess(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final profile = context.read<ProfileProvider>();
  final userId = auth.userId;

  await profile.loadSubscription(userId);
  if (!context.mounted) {
    return false;
  }

  if (profile.isVip) {
    return true;
  }

  final upgraded = await FeatureGateWidget.showUpgradeSheet(
    context,
    requiredTier: SubscriptionTier.vip,
  );
  if (!context.mounted) {
    return false;
  }

  await profile.loadSubscription(userId);
  return upgraded || profile.isVip;
}

/// Navigate to subscriptions screen directly.
Future<void> openSubscriptionPaywall(BuildContext context) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const SubscriptionScreen(),
    ),
  );
}
