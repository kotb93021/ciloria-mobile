import 'dart:io' show Platform;

/// Localized search query for nearby dermatology clinics (no GPS from our app).
String dermatologyClinicSearchQuery({required bool isArabic}) => isArabic
    ? 'عيادات جلدية قريبة'
    : 'dermatology clinics near me';

/// Platform maps URI. Android uses geo intent; iOS uses Apple Maps web URL.
///
/// Our app does **not** request location permission and does not read/send
/// coordinates — the maps app resolves "near me" / geo:0,0 itself.
Uri buildDermatologyClinicMapsUri({
  required bool isArabic,
  bool? isIos,
}) {
  final query = dermatologyClinicSearchQuery(isArabic: isArabic);
  final encoded = Uri.encodeComponent(query);
  final ios = isIos ?? Platform.isIOS;
  if (ios) {
    return Uri.parse('https://maps.apple.com/?q=$encoded');
  }
  return Uri.parse('geo:0,0?q=$encoded');
}
