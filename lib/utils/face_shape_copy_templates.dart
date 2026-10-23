import '../l10n/app_localizations.dart';

/// Client-side templates for face-shape report prose.
///
/// Gemini returns compact facts only (shape / confidence / short note).
/// Friendly Ciloria wording is assembled here — same pattern as
/// [ScanCopyTemplates].
abstract final class FaceShapeCopyTemplates {
  static const shapes = <String>[
    'oval',
    'round',
    'square',
    'heart',
    'diamond',
    'oblong',
  ];

  static String title(AppLocalizations l10n, String shape) {
    return l10n.faceShapeTitle(shape);
  }

  static String description(AppLocalizations l10n, String shape) {
    return l10n.faceShapeDescription(shape);
  }

  static String why(AppLocalizations l10n, String shape) {
    return l10n.faceShapeWhy(shape);
  }

  static String suits(AppLocalizations l10n, String shape) {
    return l10n.faceShapeSuits(shape);
  }

  static String shareCaption(AppLocalizations l10n, String shape) {
    return l10n.faceShapeShareCaption(shape);
  }
}
