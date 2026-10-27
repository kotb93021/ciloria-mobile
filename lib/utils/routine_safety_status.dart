/// Derived hub chip state — never stored; never claims the routine is "safe".
enum RoutineSafetyChipState {
  /// Fewer than 2 products with resolvable INCI (checked_count < 2).
  grey,

  /// checked_count ≥ 2, no usage tips, no irritation finding.
  calm,

  /// One or more actionable usage tips.
  amber,

  /// Irritation detective has a top finding (wins over amber).
  amberRed,
}

RoutineSafetyChipState deriveRoutineSafetyChipState({
  required int checkedCount,
  required int actionableTipCount,
  required bool hasIrritationFinding,
}) {
  if (checkedCount < 2) {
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
