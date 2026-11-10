import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PROMPT 46 — contract parsers.
///
/// Prefer copying JSON from
/// `nadara_core/tests/fixtures/contract/` into `test/fixtures/contract/`
/// and parsing with real mobile models. Until that directory exists upstream,
/// this stub skips with a clear message.
void main() {
  test('contract fixtures not published yet — skip parsers', () {
    final coreDir = Directory(
      r'C:\Users\omar\Desktop\nadara_core\tests\fixtures\contract',
    );
    final localDir = Directory('test/fixtures/contract');
    final coreReady = coreDir.existsSync() &&
        coreDir.listSync().whereType<File>().any((f) => f.path.endsWith('.json'));
    final localReady = localDir.existsSync() &&
        localDir
            .listSync()
            .whereType<File>()
            .any((f) => f.path.endsWith('.json'));

    if (!coreReady && !localReady) {
      // ignore: avoid_print
      print(
        'SKIP: nadara_core/tests/fixtures/contract/ has no JSON yet; '
        'see docs/PROMPT46_CONTRACT_MISMATCHES.md',
      );
      return;
    }

    fail(
      'Contract fixtures are available — replace this stub with real '
      'test/contract/* parser tests using mobile models.',
    );
  });
}
