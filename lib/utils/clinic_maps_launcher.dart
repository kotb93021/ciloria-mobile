import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import 'clinic_maps_uri.dart';

typedef UrlLauncher = Future<bool> Function(
  Uri uri, {
  LaunchMode mode,
});

/// HTTPS Google Maps search fallback when the Android geo: intent fails.
Uri googleMapsSearchUri({required AppLocalizations l10n}) {
  final query = dermatologyClinicSearchQuery(l10n);
  return Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(query)}',
  );
}

/// Open clinic maps. Does **not** gate on [canLaunchUrl].
///
/// Android: try `geo:` first, then Google Maps HTTPS search.
/// iOS: Apple Maps HTTPS only (no extra Info.plist schemes needed).
/// Returns `true` if any launch succeeded.
Future<bool> openDermatologyClinicMaps({
  required AppLocalizations l10n,
  bool? isIos,
  UrlLauncher launcher = launchUrl,
}) async {
  final ios = isIos;
  final primary = buildDermatologyClinicMapsUri(l10n: l10n, isIos: ios);
  final primaryOk = await _tryLaunch(launcher, primary);
  if (primaryOk) {
    return true;
  }

  // Android geo failed / no maps app → HTTPS Google Maps search.
  final useIos = ios ?? primary.scheme == 'https';
  if (!useIos) {
    return _tryLaunch(launcher, googleMapsSearchUri(l10n: l10n));
  }
  return false;
}

Future<bool> _tryLaunch(UrlLauncher launcher, Uri uri) async {
  try {
    return await launcher(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
