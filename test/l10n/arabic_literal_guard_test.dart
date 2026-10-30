import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

Set<String> _loadAllowlist(File file) {
  final out = <String>{};
  for (final raw in file.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final sep = line.indexOf(' — ');
    final path = (sep >= 0 ? line.substring(0, sep) : line).trim().replaceAll('\\', '/');
    if (path.isNotEmpty) out.add(path);
  }
  return out;
}

void main() {
  test('no Arabic-script literals under lib/ outside lib/l10n/ (except allowlist)',
      () {
    final root = Directory('lib');
    final allowlistFile = File('test/l10n/arabic_literal_allowlist.txt');
    expect(allowlistFile.existsSync(), isTrue);
    final allowed = _loadAllowlist(allowlistFile);

    final violations = <String>[];
    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final rel = entity.path.replaceAll('\\', '/');
      if (rel.contains('/l10n/')) continue;
      if (allowed.any((a) => rel.endsWith(a) || rel.contains(a))) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_arabic.hasMatch(lines[i])) {
          violations.add('$rel:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Arabic literals must live in lib/l10n/ or be allowlisted.\n${violations.take(40).join('\n')}',
    );
  });
}
