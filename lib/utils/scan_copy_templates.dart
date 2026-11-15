import '../l10n/app_localizations.dart';
import '../models/scan_analysis_result.dart';
import 'scan_check.dart';

/// Tip branch driven by the first concerning ingredient (client-side only).
enum FlagTipCategory {
  drying,
  fragrance,
  comedogenic,
  general,
}

/// Client-side templates for scan report prose.
///
/// Gemini returns compact facts only (score / flags / alt ids). Friendly
/// verdict wording is assembled here to cut expensive output tokens.
abstract final class ScanCopyTemplates {
  static String verdictText(
    AppLocalizations l10n,
    ScanAnalysisResult result, {
    String skinType = '',
  }) {
    final cached = result.medicalVerdict.trim();
    if (cached.isNotEmpty) {
      return cached;
    }

    final score = result.safetyScore;
    final harmfulCount = scanFlaggedCount(
      harmfulCount: result.harmfulIngredients.length,
      personalTriggerMatchCount: result.personalTriggerMatches.length,
    );
    final fits = result.skinTypeCompatibility;
    final skin = _skinLabel(l10n, skinType);
    final topFlagRaw = result.harmfulIngredients.isNotEmpty
        ? result.harmfulIngredients.first.name
        : (result.personalTriggerMatches.isNotEmpty
            ? result.personalTriggerMatches.first.ingredient
            : '');
    final topFlag = topFlagRaw.trim().replaceAll(RegExp(r'\.+$'), '');

    if (result.isSafe) {
      return l10n.scanTemplateVerdictSafe(score, skin);
    }
    if (!fits && harmfulCount > 0) {
      return l10n.scanTemplateVerdictMismatchAndFlags(
        score,
        skin,
        harmfulCount,
        topFlag,
      );
    }
    if (!fits) {
      return l10n.scanTemplateVerdictMismatch(score, skin);
    }
    return l10n.scanTemplateVerdictFlags(score, skin, harmfulCount, topFlag);
  }

  static String naturalTip(
    AppLocalizations l10n,
    ScanAnalysisResult result, {
    String skinType = '',
  }) {
    final cached = result.naturalTip.trim();
    if (cached.isNotEmpty) {
      return cached;
    }
    final skin = _skinLabel(l10n, skinType);
    if (result.isSafe) {
      return l10n.scanTemplateNaturalTipSafe(skin);
    }
    if (result.harmfulIngredients.isEmpty) {
      // Mismatch / caution with no flagged ingredient — skin-type tip.
      return l10n.scanTemplateNaturalTipCaution(skin);
    }

    final top = result.harmfulIngredients.first;
    return switch (classifyFlag(top.name, top.reason)) {
      FlagTipCategory.drying => l10n.scanTemplateNaturalTipDrying(skin),
      FlagTipCategory.fragrance => l10n.scanTemplateNaturalTipFragrance(skin),
      FlagTipCategory.comedogenic =>
        l10n.scanTemplateNaturalTipComedogenic(skin),
      FlagTipCategory.general => l10n.scanTemplateNaturalTipCaution(skin),
    };
  }

  static String alternativeReason(
    AppLocalizations l10n,
    RecommendedAlternative alt, {
    String skinType = '',
  }) {
    final cached = alt.reason.trim();
    if (cached.isNotEmpty) {
      return cached;
    }
    return l10n.scanTemplateAltReason(
      alt.categoryKey,
      _skinLabel(l10n, skinType),
    );
  }

  /// Infer tip category from ingredient name + short Gemini why-clause.
  /// No AI — keyword rules only (EN + AR).
  static FlagTipCategory classifyFlag(String name, String reason) {
    final nameL = name.toLowerCase().trim();
    final reasonL = reason.toLowerCase();
    final blob = '$nameL $reasonL';

    if (_matchesAny(blob, _fragranceKeys)) {
      return FlagTipCategory.fragrance;
    }
    if (_isDryingFlag(nameL, reasonL)) {
      return FlagTipCategory.drying;
    }
    if (_matchesAny(blob, _comedogenicKeys)) {
      return FlagTipCategory.comedogenic;
    }
    return FlagTipCategory.general;
  }

  static bool _isDryingFlag(String nameL, String reasonL) {
    if (_matchesAny(nameL, _fattyAlcoholKeys)) {
      return false;
    }
    if (_matchesAny(reasonL, _dryingReasonKeys)) {
      return true;
    }
    if (_matchesAny(nameL, _dryingNameKeys)) {
      return true;
    }
    // Bare "alcohol" / "كحول" but not fatty alcohols (handled above).
    if (RegExp(r'(^|[^a-z])alcohol([^a-z]|$)').hasMatch(nameL)) {
      return true;
    }
    return nameL.contains('كحول');
  }

  static String _skinLabel(AppLocalizations l10n, String skinType) {
    final label = l10n.skinTypeShort(skinType.trim().isEmpty ? null : skinType);
    if (label == l10n.unspecified) {
      return l10n.skinPossessiveFallback;
    }
    return label;
  }

  static bool _matchesAny(String blob, List<String> keys) {
    for (final key in keys) {
      if (blob.contains(key)) return true;
    }
    return false;
  }

  static const _fragranceKeys = <String>[
    'parfum',
    'fragrance',
    'perfume',
    'aroma',
    'معطر',
    'عطر',
    'رائحة',
  ];

  static const _fattyAlcoholKeys = <String>[
    'cetyl alcohol',
    'stearyl alcohol',
    'cetearyl alcohol',
    'behenyl alcohol',
    'lanolin alcohol',
    'myristyl alcohol',
  ];

  static const _dryingNameKeys = <String>[
    'alcohol denat',
    'ethanol',
    'isopropyl alcohol',
    'sd alcohol',
    'methanol',
    'sodium lauryl sulfate',
    'sodium laureth sulfate',
    'ammonium lauryl',
    'sls',
    'sles',
    'sulfate',
    'sulphate',
    'كبريتات',
  ];

  static const _dryingReasonKeys = <String>[
    'يجفف',
    'مجفف',
    'dehydrat',
    'drying',
    'stripping',
  ];

  static const _comedogenicKeys = <String>[
    'isopropyl myristate',
    'isopropyl palmitate',
    'myristyl myristate',
    'coconut oil',
    'cocos nucifera',
    'cocoa butter',
    'theobroma',
    'mineral oil',
    'paraffinum',
    'laureth-4',
    'comedogenic',
    'pore-clog',
    'clog',
    'مسد',
    'يسد',
    'المسام',
    'مسام',
  ];
}
