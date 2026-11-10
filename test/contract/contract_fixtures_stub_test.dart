import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PROMPT 46 — stub replaced by [prompt46_contract_parsers_test.dart].
/// Kept as a presence check so CI notices if fixtures vanish.
void main() {
  test('contract fixtures are present on disk', () {
    final localDir = Directory('test/fixtures/contract');
    expect(localDir.existsSync(), isTrue);
    final jsonFiles = localDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(
      jsonFiles.length,
      greaterThanOrEqualTo(20),
      reason: 'run core scripts/sync_contract_fixtures.ps1',
    );
  });
}
