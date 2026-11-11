// PROMPT 46E — guard against known bad Arabic tokens in user-visible surfaces.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _badTokens = <String>[
  'أرفع',
  'الباهتة',
  'السرفكتانت',
  'المرتّبة',
  'بيليّن',
];

final _lamLatin = RegExp(r'لـ\s*[A-Za-z]');
final _benzoylIncomplete = RegExp(r'بنزويل(?!\s*بيروكسيد)');

bool _skipPath(String path) {
  final norm = path.replaceAll('\\', '/');
  if (norm.contains('/test/')) return true;
  if (norm.endsWith('prompt46e_arabic_token_guard_test.dart')) return true;
  return false;
}

void main() {
  test('no banned Arabic tokens in lib/ or fixtures', () {
    final roots = <Directory>[
      Directory('lib'),
      Directory('test/fixtures'),
    ];
    final hits = <String>[];
    for (final root in roots) {
      if (!root.existsSync()) continue;
      for (final entity in root.listSync(recursive: true)) {
        if (entity is! File) continue;
        final path = entity.path;
        if (_skipPath(path)) continue;
        if (!(path.endsWith('.dart') ||
            path.endsWith('.arb') ||
            path.endsWith('.json'))) {
          continue;
        }
        final text = entity.readAsStringSync();
        for (final tok in _badTokens) {
          if (text.contains(tok)) {
            hits.add('$path :: $tok');
          }
        }
        if (_benzoylIncomplete.hasMatch(text)) {
          hits.add('$path :: بنزويل without بيروكسيد');
        }
        // Fixtures / guidance copy only — skip l10n VIP "الـ Undertone" style UI.
        if (path.replaceAll('\\', '/').contains('/fixtures/') &&
            _lamLatin.hasMatch(text)) {
          hits.add('$path :: لـ+Latin');
        }
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
