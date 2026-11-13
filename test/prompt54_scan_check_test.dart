// PROMPT 54 addendum — ONE passed-check rule.
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/utils/scan_check.dart';

import 'prompt54_builder_harness.dart';

bool _legacyIsSafe({
  required bool noVerdict,
  required int score,
  required bool skinOk,
  required int flagged,
}) =>
    !noVerdict && score >= 7 && skinOk && flagged == 0;

void main() {
  test('passes today exactly when the legacy isSafe rule did', () {
    for (final noVerdict in [false, true]) {
      for (var score = 0; score <= 10; score++) {
        for (final skinOk in [false, true]) {
          for (final flagged in [0, 1, 3]) {
            final state = scanCheckState(
              noVerdict: noVerdict,
              safetyScore: score,
              skinOk: skinOk,
              flaggedCount: flagged,
            );
            expect(
              passesScanCheck(state),
              _legacyIsSafe(
                noVerdict: noVerdict,
                score: score,
                skinOk: skinOk,
                flagged: flagged,
              ),
              reason: 'nv=$noVerdict s=$score ok=$skinOk f=$flagged',
            );
          }
        }
      }
    }
  });

  test('only "passed" passes today', () {
    expect(kScanCheckPassingStates, {ScanCheckState.passed});
  });

  test('amber is a one-line change (passing set) and never touches no-verdict',
      () {
    final amber = scanCheckState(
      noVerdict: false,
      safetyScore: 6,
      skinOk: true,
      flaggedCount: 0,
    );
    expect(amber, ScanCheckState.amber);
    expect(passesScanCheck(amber), isFalse);
    const withAmber = {ScanCheckState.passed, ScanCheckState.amber};
    expect(passesScanCheck(amber, passing: withAmber), isTrue);
    expect(
      passesScanCheck(ScanCheckState.noVerdict, passing: withAmber),
      isFalse,
    );
    expect(
      passesScanCheck(
        ScanCheckState.noVerdict,
        passing: ScanCheckState.values.toSet(),
      ),
      isFalse,
    );
  });

  test('stored identity_only row never passes', () {
    final item = ScanHistoryItem.fromJson(
      histRow(
        id: 9,
        label: 'Brand X',
        category: 'cleansers_removers',
        score: 0,
        skinOk: false,
        ingredients: 'Brand X Cleanser INGREDIENTS:',
      ),
    );
    expect(item.checkState, ScanCheckState.noVerdict);
    expect(item.isSafe, isFalse);
    expect(item.toAnalysisResult().isSafe, isFalse);
  });

  test('history item and scan report agree on a passed row', () {
    final item = ScanHistoryItem.fromJson(
      histRow(id: 1, label: 'Ok', category: 'sun_care'),
    );
    expect(item.isSafe, isTrue);
    expect(item.toAnalysisResult().isSafe, isTrue);
  });
}
