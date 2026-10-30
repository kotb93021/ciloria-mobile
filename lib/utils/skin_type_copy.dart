import '../l10n/app_localizations.dart';

/// Friendly Ciloria-voice blurbs for skin-type + sensitivity results.
String skinTypeResultBlurb({
  required String skinType,
  required String sensitivityLevel,
  required AppLocalizations l10n,
}) =>
    l10n.skinTypeResultBlurb(
      skinType: skinType,
      sensitivityLevel: sensitivityLevel,
    );
