import '../l10n/app_localizations.dart';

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
