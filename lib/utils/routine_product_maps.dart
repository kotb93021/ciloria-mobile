import '../models/irritation_models.dart';
import '../models/scan_history_item.dart';
import 'irritation_helpers.dart';

/// One product placed in a morning or evening routine map.
class MappedRoutineProduct {
  const MappedRoutineProduct({
    required this.name,
    required this.slot,
    this.ingredientsText = '',
  });

  final String name;

  /// `am` | `pm`
  final String slot;
  final String ingredientsText;

  Map<String, String> toApiProduct() => {
        'name': name,
        // Empty when unknown — server reports these in skipped_names.
        'ingredients_text': ingredientsText.trim(),
      };
}

/// Build morning/evening product maps from routine steps + shelf/scans.
///
/// A product lands in a slot when [matchStepProduct] finds its name inside
/// that slot's step text. Shelf-only names with no step mention are omitted
/// from maps (they still count toward "known products" via [knownProductNames]).
List<MappedRoutineProduct> buildRoutineProductMaps({
  required List<String> morningSteps,
  required List<String> eveningSteps,
  required List<String> shelfProducts,
  required List<ScanHistoryItem> scanHistory,
}) {
  final out = <MappedRoutineProduct>[];
  final seen = <String>{};

  void addFromSteps(List<String> steps, String slot) {
    for (final step in steps) {
      final match = matchStepProduct(
        stepLabel: step,
        shelfProducts: shelfProducts,
        scanHistory: scanHistory,
      );
      if (match == null || !match.linkage.eligibleForCorrelation) {
        continue;
      }
      final key = '${match.productKey}|$slot';
      if (!seen.add(key)) {
        continue;
      }
      out.add(
        MappedRoutineProduct(
          name: match.productName,
          slot: slot,
          ingredientsText: match.ingredientsText,
        ),
      );
    }
  }

  addFromSteps(morningSteps, 'am');
  addFromSteps(eveningSteps, 'pm');
  return out;
}

/// Unique known product names (shelf + mapped), for the grey hub chip gate.
Set<String> knownProductNames({
  required List<String> shelfProducts,
  required List<MappedRoutineProduct> maps,
}) {
  final names = <String>{};
  for (final raw in shelfProducts) {
    final n = raw.trim();
    if (n.isNotEmpty) {
      names.add(productKeyFromName(n));
    }
  }
  for (final p in maps) {
    final n = p.name.trim();
    if (n.isNotEmpty) {
      names.add(productKeyFromName(n));
    }
  }
  return names;
}

/// Stable fingerprint so cache invalidates when maps change.
String routineProductMapsFingerprint(List<MappedRoutineProduct> maps) {
  final rows = [
    for (final p in maps) '${p.slot}:${productKeyFromName(p.name)}',
  ]..sort();
  return rows.join('|');
}
