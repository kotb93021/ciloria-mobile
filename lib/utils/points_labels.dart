import '../l10n/app_localizations.dart';
import '../models/points_models.dart';

final _arabicScript = RegExp(r'[\u0600-\u06FF]');

/// Localized labels for points events / missions (codes → copy at render time).
String pointsMissionLabel(String eventType, AppLocalizations l10n) =>
    l10n.pointsMissionLabel(eventType);

String pointsLedgerLabel(String eventType, AppLocalizations l10n) =>
    l10n.pointsLedgerLabel(eventType);

String pointsRelativeDay(
  String dayKey,
  AppLocalizations l10n, {
  DateTime? now,
}) =>
    l10n.pointsRelativeDay(dayKey, now: now);

/// Map legacy Arabic titles (or type) to a stable reward code.
String rewardCodeFor(RewardItem reward) {
  final explicit = reward.code.trim();
  if (explicit.isNotEmpty) return explicit;
  final fromTitle = AppLocalizations.rewardCodeForArabicTitle(reward.title);
  if (fromTitle != null) return fromTitle;
  switch (reward.type.toLowerCase()) {
    case 'product':
      return 'skincare_gift';
    case 'code':
      return 'exclusive_promo_code';
    case 'coupon':
    default:
      return 'discount_coupon';
  }
}

/// Render-time reward title — never leave Arabic server text on an EN UI.
String rewardTitleLabel(RewardItem reward, AppLocalizations l10n) {
  final code = rewardCodeFor(reward);
  if (l10n.isArabic) {
    final t = reward.title.trim();
    if (t.isNotEmpty) return t;
    return l10n.rewardTitleForCode(code, fallbackType: reward.type);
  }
  final t = reward.title.trim();
  if (t.isNotEmpty && !_arabicScript.hasMatch(t)) return t;
  return l10n.rewardTitleForCode(code, fallbackType: reward.type);
}

String rewardDescriptionLabel(RewardItem reward, AppLocalizations l10n) {
  final code = rewardCodeFor(reward);
  if (l10n.isArabic) {
    final d = reward.description.trim();
    if (d.isNotEmpty) return d;
    return l10n.rewardDescriptionForCode(code);
  }
  final d = reward.description.trim();
  if (d.isNotEmpty && !_arabicScript.hasMatch(d)) return d;
  return l10n.rewardDescriptionForCode(code);
}
