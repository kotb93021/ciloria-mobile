/// Derived hub chip state — never stored; never claims the routine is "safe".
enum RoutineSafetyChipState {
  /// Fewer than 2 known products.
  grey,

  /// ≥2 products, no usage tips, no irritation finding.
  calm,

  /// One or more actionable usage tips.
  amber,

  /// Irritation detective has a top finding (wins over amber).
  amberRed,
}

RoutineSafetyChipState deriveRoutineSafetyChipState({
  required int knownProductCount,
  required int actionableTipCount,
  required bool hasIrritationFinding,
}) {
  if (knownProductCount < 2) {
    return RoutineSafetyChipState.grey;
  }
  if (hasIrritationFinding) {
    return RoutineSafetyChipState.amberRed;
  }
  if (actionableTipCount > 0) {
    return RoutineSafetyChipState.amber;
  }
  return RoutineSafetyChipState.calm;
}
