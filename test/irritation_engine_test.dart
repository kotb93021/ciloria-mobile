import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/irritation_storage.dart';
import 'package:nadara_mobile/models/irritation_models.dart';
import 'package:nadara_mobile/utils/irritation_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const userId = 'u-engine';
  var stepCounter = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    stepCounter = 0;
  });


  Future<void> seedUse({
    required String name,
    required DateTime at,
    String ingredients = '',
    ProductLinkage linkage = ProductLinkage.namedShelf,
  }) {
    // Distinct stepIndex so same-day uses are not deduped by storage.
    final step = stepCounter++;
    return IrritationStorage.logProductUse(
      userId: userId,
      productKey: name.toLowerCase(),
      productName: name,
      slot: 'morning',
      stepIndex: step,
      ingredientsText: ingredients,
      linkage: linkage,
      usedAt: at,
    );
  }

  Future<void> seedSignal(DateTime at, {IrritationSignalKind kind = IrritationSignalKind.comfort, int weight = 1}) {
    return IrritationStorage.addSignal(
      userId: userId,
      kind: kind,
      weight: weight,
      at: at,
    );
  }

  test('min uses 3 and min hits 2 required', () async {
    final t0 = DateTime(2026, 10, 20, 10);
    // 2 uses + 2 hits → below minUses
    await seedUse(name: 'A', at: t0);
    await seedUse(name: 'A', at: t0.add(const Duration(hours: 1)));
    await seedSignal(t0.add(const Duration(hours: 2)));
    await seedSignal(t0.add(const Duration(hours: 3)));
    var findings = await IrritationEngine.recompute(userId);
    expect(findings, isEmpty);

    // Third use linked → qualifies
    await seedUse(name: 'A', at: t0.add(const Duration(hours: 4)));
    await seedSignal(t0.add(const Duration(hours: 5)));
    findings = await IrritationEngine.recompute(userId);
    // 3 uses, hits at signals for uses before each signal — need ≥2 hits
    expect(findings, isNotEmpty);
    expect(findings.first.totalUses, greaterThanOrEqualTo(3));
    expect(findings.first.irritationHits, greaterThanOrEqualTo(2));
  });

  test('72h lookback: exactly 72h counts, 72h+1s does not', () async {
    SharedPreferences.setMockInitialValues({});
    final signalAt = DateTime(2026, 10, 25, 12);
    final exactly = signalAt.subtract(const Duration(hours: 72));
    final tooOld = signalAt.subtract(const Duration(hours: 72, seconds: 1));

    // Product E: 3 uses at exactly-72h boundary + one more near signal
    await seedUse(name: 'Exact', at: exactly);
    await seedUse(name: 'Exact', at: exactly.add(const Duration(hours: 1)));
    await seedUse(name: 'Exact', at: exactly.add(const Duration(hours: 2)));
    await seedSignal(signalAt);
    await seedSignal(signalAt.add(const Duration(hours: 1)));
    var findings = await IrritationEngine.recompute(userId);
    expect(
      findings.any((f) => f.displayName == 'Exact'),
      isTrue,
      reason: 'usage exactly 72h before signal must count',
    );

    SharedPreferences.setMockInitialValues({});
    stepCounter = 0;
    // All three uses sit just outside the 72h window (not only the first).
    await seedUse(name: 'Old', at: tooOld);
    await seedUse(name: 'Old', at: tooOld.subtract(const Duration(seconds: 30)));
    await seedUse(name: 'Old', at: tooOld.subtract(const Duration(minutes: 1)));
    await seedSignal(signalAt);
    await seedSignal(signalAt.add(const Duration(hours: 1)));
    findings = await IrritationEngine.recompute(userId);
    expect(
      findings.any((f) => f.displayName == 'Old'),
      isFalse,
      reason: 'usage 72h+1s before signal must not count',
    );
  });

  test('usage after signal is ignored', () async {
    SharedPreferences.setMockInitialValues({});
    final signalAt = DateTime(2026, 10, 25, 12);
    await seedSignal(signalAt);
    await seedSignal(signalAt.add(const Duration(minutes: 30)));
    // All uses AFTER signals
    await seedUse(name: 'After', at: signalAt.add(const Duration(hours: 1)));
    await seedUse(name: 'After', at: signalAt.add(const Duration(hours: 2)));
    await seedUse(name: 'After', at: signalAt.add(const Duration(hours: 3)));
    final findings = await IrritationEngine.recompute(userId);
    expect(findings, isEmpty);
  });

  test('non-eligible linkage ignored', () async {
    SharedPreferences.setMockInitialValues({});
    final t0 = DateTime(2026, 10, 20, 10);
    for (var i = 0; i < 3; i++) {
      await seedUse(
        name: 'Weak',
        at: t0.add(Duration(hours: i)),
        linkage: ProductLinkage.stepText,
      );
    }
    await seedSignal(t0.add(const Duration(hours: 4)));
    await seedSignal(t0.add(const Duration(hours: 5)));
    final findings = await IrritationEngine.recompute(userId);
    expect(findings, isEmpty);
  });

  test('shared-INCI path emits ingredient finding', () async {
    SharedPreferences.setMockInitialValues({});
    final t0 = DateTime(2026, 10, 20, 8);
    final inci = 'niacinamide, aqua, glycerin';
    for (var i = 0; i < 3; i++) {
      await seedUse(
        name: 'ProdA',
        at: t0.add(Duration(hours: i)),
        ingredients: inci,
        linkage: ProductLinkage.scanned,
      );
      await seedUse(
        name: 'ProdB',
        at: t0.add(Duration(hours: i, minutes: 30)),
        ingredients: inci,
        linkage: ProductLinkage.scanned,
      );
    }
    await seedSignal(t0.add(const Duration(hours: 10)));
    await seedSignal(t0.add(const Duration(hours: 11)));
    final findings = await IrritationEngine.recompute(userId);
    expect(findings.any((f) => f.isIngredient), isTrue);
    expect(
      findings.any((f) => f.displayName.contains('niacinamide')),
      isTrue,
    );
  });

  test('manual signal weight is 1', () async {
    SharedPreferences.setMockInitialValues({});
    final signal = await IrritationStorage.addSignal(
      userId: userId,
      kind: IrritationSignalKind.manual,
      weight: 1,
      note: 'manual_hub',
    );
    expect(signal.kind, IrritationSignalKind.manual);
    expect(signal.weight, 1);
    final stored = await IrritationStorage.readSignals(userId);
    expect(stored.single.kind, IrritationSignalKind.manual);
    expect(stored.single.weight, 1);
  });
}
