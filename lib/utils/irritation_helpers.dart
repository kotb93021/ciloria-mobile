import '../models/face_scan_result.dart';
import '../models/irritation_models.dart';
import '../models/scan_history_item.dart';

/// Split INCI / ingredients_text into normalized tokens.
List<String> parseInciTokens(String? text) {
  if (text == null || text.trim().isEmpty) {
    return const [];
  }
  final cleaned = text
      .replaceAll('\n', ',')
      .replaceAll(';', ',')
      .replaceAll('•', ',')
      .replaceAll('|', ',');
  final parts = cleaned.split(',');
  final out = <String>[];
  final seen = <String>{};
  for (final part in parts) {
    var token = part.trim().toLowerCase();
    token = token.replaceAll(RegExp(r'\s+'), ' ');
    token = token.replaceAll(RegExp(r'^\d+(\.\d+)?%\s*'), '');
    if (token.length < 3) {
      continue;
    }
    if (_isNoiseIngredient(token)) {
      continue;
    }
    if (seen.add(token)) {
      out.add(token);
    }
  }
  return out;
}

bool _isNoiseIngredient(String token) {
  const noise = {
    'water',
    'aqua',
    'eau',
    'glycerin',
    'glycerine',
    'glycerol',
    'phenoxyethanol',
    'caprylyl glycol',
    'propanediol',
    'butylene glycol',
    'propylene glycol',
    'xanthan gum',
    'carbomer',
    'disodium edta',
    'tetrasodium edta',
    'sodium chloride',
    'citric acid',
    'sodium citrate',
    'sodium hydroxide',
    'potassium hydroxide',
    'tocopherol',
    'tocopheryl acetate',
    'fragrance',
    'parfum',
    'perfume',
  };
  return noise.contains(token);
}

String productKeyFromName(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Keep only scans from the last [days] (default 120) before in-memory matching.
List<ScanHistoryItem> recentScanHistory(
  List<ScanHistoryItem> scanHistory, {
  int days = 120,
}) {
  if (scanHistory.isEmpty || days <= 0) {
    return scanHistory;
  }
  final cutoff = DateTime.now().subtract(Duration(days: days));
  return [
    for (final item in scanHistory)
      if (item.scanDate.isAfter(cutoff)) item,
  ];
}

/// Best-effort step → product link from shelf names + scan archive.
///
/// Only returns a match when the **product name appears inside the step
/// text** (substring). Index/round-robin guessing is intentionally not done
/// here — those links are too weak for correlation.
ChecklistStepProduct? matchStepProduct({
  required String stepLabel,
  required List<String> shelfProducts,
  required List<ScanHistoryItem> scanHistory,
}) {
  final history = recentScanHistory(scanHistory);
  final step = stepLabel.toLowerCase();
  if (step.isEmpty) {
    return null;
  }

  String? bestName;
  var bestLen = 0;
  for (final name in shelfProducts) {
    final n = name.trim();
    if (n.length < 2) {
      continue;
    }
    if (step.contains(n.toLowerCase()) && n.length > bestLen) {
      bestName = n;
      bestLen = n.length;
    }
  }
  for (final item in history) {
    final n = item.productLabel.trim();
    if (n.length < 2) {
      continue;
    }
    if (step.contains(n.toLowerCase()) && n.length > bestLen) {
      bestName = n;
      bestLen = n.length;
    }
  }

  if (bestName == null) {
    return null;
  }

  final ingredients = _ingredientsForName(bestName, history);
  return ChecklistStepProduct(
    productKey: productKeyFromName(bestName),
    productName: bestName,
    ingredientsText: ingredients,
    linkage: ingredients.trim().isNotEmpty
        ? ProductLinkage.scanned
        : ProductLinkage.namedShelf,
  );
}

/// Fraction of [shelfProducts] with no INCI in [scanHistory] (0–1).
double unscannedShelfFraction({
  required List<String> shelfProducts,
  required List<ScanHistoryItem> scanHistory,
}) {
  final names = shelfProducts.map((e) => e.trim()).where((e) => e.isNotEmpty);
  if (names.isEmpty) {
    return 1;
  }
  var unscanned = 0;
  var total = 0;
  for (final name in names) {
    total += 1;
    if (_ingredientsForName(name, scanHistory).trim().isEmpty) {
      unscanned += 1;
    }
  }
  return unscanned / total;
}

/// Show “scan for better accuracy” when ≥ [threshold] of shelf is unscanned.
bool shouldShowScanAccuracyTip({
  required List<String> shelfProducts,
  required List<ScanHistoryItem> scanHistory,
  double threshold = 0.5,
}) {
  if (shelfProducts.where((e) => e.trim().isNotEmpty).isEmpty) {
    // Profile routine with no shelf products → tip when she has any history
    // of step-only logs, handled by caller via usage stats.
    return scanHistory.isEmpty;
  }
  return unscannedShelfFraction(
        shelfProducts: shelfProducts,
        scanHistory: scanHistory,
      ) >=
      threshold;
}

String _ingredientsForName(String name, List<ScanHistoryItem> history) {
  final key = productKeyFromName(name);
  for (final item in history) {
    if (productKeyFromName(item.productLabel) == key) {
      return item.ingredientsText;
    }
    if (item.productLabel.toLowerCase().contains(key) ||
        key.contains(productKeyFromName(item.productLabel))) {
      return item.ingredientsText;
    }
  }
  return '';
}

/// Face-scan dip vs recent moving average → irritation signal?
bool faceScanSuggestsIrritation({
  required FaceScanResult latest,
  required List<FaceScanResult> priorScans,
  int lookback = 5,
  double overallDrop = 1.5,
  double acneDrop = 2.0,
}) {
  final prior = priorScans
      .where((s) => s.faceScanId != latest.faceScanId)
      .take(lookback)
      .toList();
  if (prior.isEmpty) {
    return false;
  }
  final avgOverall =
      prior.map((s) => s.overallScore).reduce((a, b) => a + b) / prior.length;
  final avgAcne =
      prior.map((s) => s.acneScore).reduce((a, b) => a + b) / prior.length;
  final avgRadiance =
      prior.map((s) => s.radianceScore).reduce((a, b) => a + b) / prior.length;

  if (latest.overallScore <= avgOverall - overallDrop) {
    return true;
  }
  if (latest.acneScore <= avgAcne - acneDrop) {
    return true;
  }
  if (latest.radianceScore <= avgRadiance - overallDrop) {
    return true;
  }
  return false;
}
