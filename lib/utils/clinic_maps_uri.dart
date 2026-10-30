import 'dart:io' show Platform;

import '../l10n/app_localizations.dart';

/// Localized search query for nearby dermatology clinics (no GPS from our app).
String dermatologyClinicSearchQuery(AppLocalizations l10n) =>
    l10n.clinicMapsSearchQuery;

/// Platform maps URI. Android uses geo intent; iOS uses Apple Maps web URL.
///
/// Our app does **not** request location permission and does not read/send
/// coordinates — the maps app resolves "near me" / geo:0,0 itself.
Uri buildDermatologyClinicMapsUri({
  required AppLocalizations l10n,
  bool? isIos,
}) {
  final query = dermatologyClinicSearchQuery(l10n);
  final encoded = Uri.encodeComponent(query);
  final ios = isIos ?? Platform.isIOS;
  if (ios) {
    return Uri.parse('https://maps.apple.com/?q=$encoded');
  }
  return Uri.parse('geo:0,0?q=$encoded');
}
