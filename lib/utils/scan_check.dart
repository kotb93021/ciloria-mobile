/// PROMPT 54 — the ONE "passed her check" rule.
///
/// Used by the scan report, scan history, the routine builder, the care
/// course readiness timeline and the shelf. Mirrors the server rule
/// `owned_products_eligibility.scan_is_concerning` (score >= 7, skin match,
/// no flagged ingredients) plus the client no-verdict tiers.
library;

enum ScanCheckState {
  /// Score >= [kScanCheckPassMinScore], skin match, nothing flagged.
  passed,

  /// Reserved for a future amber tier: skin match, nothing flagged, score in
  /// [kScanCheckAmberMinScore, kScanCheckPassMinScore). Not passing today.
  amber,

  /// Flagged ingredients, skin mismatch, or a low score.
  notPassed,

  /// identity_only / partial / unverified — no verdict, never selectable.
  noVerdict,
}

const int kScanCheckPassMinScore = 7;
const int kScanCheckAmberMinScore = 5;

/// States that count as "passed the check". Enabling amber is a one-line
/// change: add [ScanCheckState.amber] here.
const Set<ScanCheckState> kScanCheckPassingStates = {ScanCheckState.passed};

/// PROMPT 55A — how many flags count against the pass rule.
///
/// A personal trigger match (an ingredient she told us bothers her skin) is
/// always a flag. The server normally also lists it under
/// `harmful_ingredients`, so the two lists overlap: only the larger one is
/// used, which keeps the count honest without double counting. The rule
/// itself (`flaggedCount > 0 => notPassed`) stays in [scanCheckState].
int scanFlaggedCount({
  required int harmfulCount,
  required int personalTriggerMatchCount,
}) =>
    harmfulCount >= personalTriggerMatchCount
        ? harmfulCount
        : personalTriggerMatchCount;

ScanCheckState scanCheckState({
  required bool noVerdict,
  required int safetyScore,
  required bool skinOk,
  required int flaggedCount,
}) {
  if (noVerdict) return ScanCheckState.noVerdict;
  if (flaggedCount > 0 || !skinOk) return ScanCheckState.notPassed;
  if (safetyScore >= kScanCheckPassMinScore) return ScanCheckState.passed;
  if (safetyScore >= kScanCheckAmberMinScore) return ScanCheckState.amber;
  return ScanCheckState.notPassed;
}

bool passesScanCheck(
  ScanCheckState state, {
  Set<ScanCheckState> passing = kScanCheckPassingStates,
}) =>
    state != ScanCheckState.noVerdict && passing.contains(state);
