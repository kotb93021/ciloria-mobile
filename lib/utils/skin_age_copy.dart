import '../l10n/app_localizations.dart';

/// Supportive copy comparing estimated skin age to chronological age.
String skinAgeSupportMessage({
  required int estimatedSkinAge,
  required int? chronologicalAge,
  required AppLocalizations l10n,
}) =>
    l10n.skinAgeSupportMessage(
      estimatedSkinAge: estimatedSkinAge,
      chronologicalAge: chronologicalAge,
    );

int? chronologicalAgeFromBirthDate(Object? raw) {
  if (raw == null) {
    return null;
  }
  final parsed = DateTime.tryParse(raw.toString().trim());
  if (parsed == null) {
    return null;
  }
  final today = DateTime.now();
  var age = today.year - parsed.year;
  final hadBirthday = today.month > parsed.month ||
      (today.month == parsed.month && today.day >= parsed.day);
  if (!hadBirthday) {
    age -= 1;
  }
  if (age < 10 || age > 100) {
    return null;
  }
  return age;
}
