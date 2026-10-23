import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Fixed seasonal color swatches + friendly copy.
///
/// Gemini returns classification only (undertone / season). Hex palettes and
/// wording live here — same pattern as [ScanCopyTemplates] /
/// [FaceShapeCopyTemplates].
abstract final class ColorPaletteTemplates {
  static const basicSeasons = <String>[
    'spring',
    'summer',
    'autumn',
    'winter',
  ];

  static const detailedSeasons = <String>[
    'light_spring',
    'true_spring',
    'bright_spring',
    'light_summer',
    'true_summer',
    'soft_summer',
    'soft_autumn',
    'true_autumn',
    'deep_autumn',
    'deep_winter',
    'true_winter',
    'bright_winter',
  ];

  static const _basicHex = <String, List<String>>{
    'spring': [
      '#F4A261',
      '#E9C46A',
      '#2A9D8F',
      '#E76F51',
      '#F7C59F',
      '#90BE6D',
    ],
    'summer': [
      '#A8DADC',
      '#457B9D',
      '#CDB4DB',
      '#FFAFCC',
      '#B5E48C',
      '#6C757D',
    ],
    'autumn': [
      '#BC6C25',
      '#DDA15E',
      '#606C38',
      '#9C6644',
      '#E07A5F',
      '#3D405B',
    ],
    'winter': [
      '#1D3557',
      '#E63946',
      '#F1FAEE',
      '#A8DADC',
      '#6A4C93',
      '#000000',
    ],
  };

  static const _detailedHex = <String, List<String>>{
    'light_spring': [
      '#F7C59F',
      '#FFE66D',
      '#7BDFF2',
      '#FF9F1C',
      '#B8F2E6',
      '#FFCAD4',
    ],
    'true_spring': [
      '#F4A261',
      '#E9C46A',
      '#2A9D8F',
      '#E76F51',
      '#90BE6D',
      '#F77F00',
    ],
    'bright_spring': [
      '#FF6B35',
      '#FFD166',
      '#06D6A0',
      '#118AB2',
      '#EF476F',
      '#073B4C',
    ],
    'light_summer': [
      '#CDB4DB',
      '#BDE0FE',
      '#FFAFCC',
      '#A2D2FF',
      '#E2ECE9',
      '#8E9AAF',
    ],
    'true_summer': [
      '#A8DADC',
      '#457B9D',
      '#CDB4DB',
      '#FFAFCC',
      '#6C757D',
      '#B5E48C',
    ],
    'soft_summer': [
      '#9CA3AF',
      '#B8A9C9',
      '#A7C4BC',
      '#D4A5A5',
      '#7E8A97',
      '#C9B8A8',
    ],
    'soft_autumn': [
      '#C4A484',
      '#8B7355',
      '#A3B18A',
      '#D4A373',
      '#6B705C',
      '#B08968',
    ],
    'true_autumn': [
      '#BC6C25',
      '#DDA15E',
      '#606C38',
      '#9C6644',
      '#E07A5F',
      '#3D405B',
    ],
    'deep_autumn': [
      '#7F3118',
      '#9C6644',
      '#344E41',
      '#6F1D1B',
      '#B08968',
      '#1B263B',
    ],
    'deep_winter': [
      '#0D1B2A',
      '#9B2226',
      '#3A0CA3',
      '#FFFFFF',
      '#4A4E69',
      '#E0AAFF',
    ],
    'true_winter': [
      '#1D3557',
      '#E63946',
      '#F1FAEE',
      '#A8DADC',
      '#6A4C93',
      '#000000',
    ],
    'bright_winter': [
      '#FF006E',
      '#8338EC',
      '#3A86FF',
      '#FB5607',
      '#FFFFFF',
      '#000000',
    ],
  };

  static List<Color> swatchesFor({
    required String seasonBasic,
    String seasonDetailed = '',
    bool preferDetailed = false,
  }) {
    if (preferDetailed && seasonDetailed.trim().isNotEmpty) {
      final detailed = _detailedHex[seasonDetailed.trim().toLowerCase()];
      if (detailed != null) {
        return detailed.map(_colorFromHex).toList(growable: false);
      }
    }
    final basic = _basicHex[seasonBasic.trim().toLowerCase()] ??
        _basicHex['autumn']!;
    return basic.map(_colorFromHex).toList(growable: false);
  }

  static String undertoneLabel(AppLocalizations l10n, String undertone) {
    return l10n.colorUndertoneLabel(undertone);
  }

  static String seasonBasicLabel(AppLocalizations l10n, String season) {
    return l10n.colorSeasonBasicLabel(season);
  }

  static String seasonDetailedLabel(AppLocalizations l10n, String season) {
    return l10n.colorSeasonDetailedLabel(season);
  }

  static String seasonDescription(
    AppLocalizations l10n, {
    required String seasonBasic,
    String seasonDetailed = '',
    bool preferDetailed = false,
  }) {
    if (preferDetailed && seasonDetailed.trim().isNotEmpty) {
      return l10n.colorSeasonDetailedDescription(seasonDetailed);
    }
    return l10n.colorSeasonBasicDescription(seasonBasic);
  }

  static String shareCaption(
    AppLocalizations l10n, {
    required String undertone,
    required String seasonBasic,
    String seasonDetailed = '',
    bool preferDetailed = false,
  }) {
    final season = preferDetailed && seasonDetailed.trim().isNotEmpty
        ? seasonDetailedLabel(l10n, seasonDetailed)
        : seasonBasicLabel(l10n, seasonBasic);
    final tone = undertoneLabel(l10n, undertone);
    return l10n.colorAnalysisShareCaption(tone, season);
  }

  static Color _colorFromHex(String hex) {
    var cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length == 6) {
      cleaned = 'FF$cleaned';
    }
    return Color(int.parse(cleaned, radix: 16));
  }
}
