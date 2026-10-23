import '../data/irritation_storage.dart';
import '../models/irritation_models.dart';
import 'irritation_helpers.dart';

/// Pure correlation engine — silent below hard thresholds.
class IrritationEngine {
  /// Look-back window before each irritation signal (hours).
  static const lookbackHours = 72;

  /// Hard gates before anything is shown.
  static const minUses = 3;
  static const minIrritationLinks = 2;

  static Future<List<IrritationFinding>> recompute(String userId) async {
    final usages = await IrritationStorage.readUsage(userId);
    final signals = await IrritationStorage.readSignals(userId);
    if (usages.isEmpty || signals.isEmpty) {
      await IrritationStorage.cacheFindings(userId, const []);
      return const [];
    }

    final byProduct = <String, _ProductAgg>{};
    for (final use in usages) {
      // Step-text / index-guess logs never enter findings.
      if (!use.eligibleForCorrelation) {
        continue;
      }
      final key = use.productKey.trim().isEmpty
          ? productKeyFromName(use.productName)
          : use.productKey;
      if (key.isEmpty) {
        continue;
      }
      final agg = byProduct.putIfAbsent(
        key,
        () => _ProductAgg(
          key: key,
          name: use.productName.trim().isEmpty ? key : use.productName.trim(),
        ),
      );
      agg.totalUses += 1;
      if (use.ingredientsText.trim().isNotEmpty) {
        agg.ingredientsText = use.ingredientsText;
      }
      if (_isLinkedToAnySignal(use.usedAt, signals)) {
        agg.irritationHits += 1;
      }
    }

    final thresholdProducts = byProduct.values
        .where(
          (p) =>
              p.totalUses >= minUses && p.irritationHits >= minIrritationLinks,
        )
        .toList();

    if (thresholdProducts.isEmpty) {
      await IrritationStorage.cacheFindings(userId, const []);
      return const [];
    }

    final findings = <IrritationFinding>[
      for (final p in thresholdProducts)
        IrritationFinding(
          targetKey: p.key,
          displayName: p.name,
          irritationHits: p.irritationHits,
          totalUses: p.totalUses,
          isIngredient: false,
        ),
    ];

    // Shared INCI across threshold products (when 2+ products qualify).
    if (thresholdProducts.length >= 2) {
      final ingredientHits = <String, _IngredientAgg>{};
      for (final p in thresholdProducts) {
        final tokens = parseInciTokens(p.ingredientsText).toSet();
        for (final token in tokens) {
          final agg = ingredientHits.putIfAbsent(
            token,
            () => _IngredientAgg(name: token),
          );
          agg.productKeys.add(p.key);
          agg.productNames.add(p.name);
        }
      }

      for (final entry in ingredientHits.entries) {
        if (entry.value.productKeys.length < 2) {
          continue;
        }
        // Relative counts: sum of linked hits / uses across products sharing it.
        var hits = 0;
        var uses = 0;
        for (final key in entry.value.productKeys) {
          final p = byProduct[key];
          if (p == null) {
            continue;
          }
          hits += p.irritationHits;
          uses += p.totalUses;
        }
        if (uses < minUses || hits < minIrritationLinks) {
          continue;
        }
        findings.add(
          IrritationFinding(
            targetKey: 'inci:${entry.key}',
            displayName: entry.key,
            irritationHits: hits,
            totalUses: uses,
            isIngredient: true,
            relatedProductNames: entry.value.productNames.toList(),
          ),
        );
      }
    }

    // Prefer ingredient findings first, then products by hit rate.
    findings.sort((a, b) {
      if (a.isIngredient != b.isIngredient) {
        return a.isIngredient ? -1 : 1;
      }
      final ar = a.irritationHits / a.totalUses;
      final br = b.irritationHits / b.totalUses;
      return br.compareTo(ar);
    });

    final ingredientNames = findings
        .where((f) => f.isIngredient)
        .map((f) => f.displayName)
        .toList();
    if (ingredientNames.isNotEmpty) {
      await IrritationStorage.addSuspectIngredients(userId, ingredientNames);
    }

    await IrritationStorage.cacheFindings(userId, findings);
    return findings;
  }

  static bool _isLinkedToAnySignal(
    DateTime usedAt,
    List<IrritationSignal> signals,
  ) {
    for (final signal in signals) {
      final start = signal.at.subtract(const Duration(hours: lookbackHours));
      // Usage must be in the window before the signal (not after).
      if (!usedAt.isAfter(signal.at) && !usedAt.isBefore(start)) {
        return true;
      }
    }
    return false;
  }
}

class _ProductAgg {
  _ProductAgg({required this.key, required this.name});

  final String key;
  String name;
  int totalUses = 0;
  int irritationHits = 0;
  String ingredientsText = '';
}

class _IngredientAgg {
  _IngredientAgg({required this.name});

  final String name;
  final Set<String> productKeys = {};
  final Set<String> productNames = {};
}
