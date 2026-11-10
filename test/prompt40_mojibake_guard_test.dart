// PROMPT 40.6 — guard against UTF-8 mojibake sneaking into source/seed/l10n.
//
// Historical source of Home "â€¢ cleanser": a Dart literal in
// lib/ui/screens/home_screen.dart Missing-essentials card used the three-char
// mojibake sequence U+00E2 U+20AC U+00A2 instead of U+2022 (•). Fixed in
// a983d77; the card itself was removed in PROMPT 40.4.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _exts = {
  '.dart',
  '.json',
  '.arb',
  '.txt',
  '.md',
  '.csv',
  '.yaml',
  '.yml',
  '.sql',
  '.py',
  '.ts',
  '.js',
};

/// Classic UTF-8-as-Latin1 mojibake sequences (PROMPT 40).
const _needles = <String>[
  '\u00e2\u20ac\u00a2', // â€¢
  '\u00e2\u20ac\u2122', // â€™
  '\u00e2\u20ac\u0153', // â€œ
  '\u00c3\u00a9', // Ã©
  '\u00c3\u00a0', // Ã
  '\u00c3\u00a1', // Ã¡
  '\u00d8\u00a7', // Ø§
  '\u00d9\u0084', // Ù„
  '\u00d9\u008a', // ÙŠ
];

bool _skipPath(File f) {
  final parts = f.uri.pathSegments.map((p) => p.toLowerCase()).toSet();
  if (parts.contains('build') ||
      parts.contains('.dart_tool') ||
      parts.contains('node_modules') ||
      parts.contains('.git') ||
      parts.contains('venv') ||
      parts.contains('.venv')) {
    return true;
  }
  final name = f.uri.pathSegments.isEmpty
      ? f.path
      : f.uri.pathSegments.last.toLowerCase();
  // This guard (and prompt45) intentionally mention mojibake needles.
  if (name == 'prompt40_mojibake_guard_test.dart') return true;
  if (name == 'prompt45_english_real_screens_guard_test.dart') return true;
  if (name == 'tool_mojibake_scan.py') return true;
  return false;
}

List<String> _scanRoot(Directory root) {
  if (!root.existsSync()) return const [];
  final hits = <String>[];
  for (final entity in root.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final path = entity.path;
    final dot = path.lastIndexOf('.');
    if (dot < 0) continue;
    final ext = path.substring(dot).toLowerCase();
    if (!_exts.contains(ext)) continue;
    if (_skipPath(entity)) continue;
    late final String text;
    try {
      text = entity.readAsStringSync();
    } catch (_) {
      continue;
    }
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      for (final needle in _needles) {
        if (line.contains(needle)) {
          hits.add('$path:${i + 1}: contains mojibake sequence');
          break;
        }
      }
    }
  }
  return hits;
}

void main() {
  test('no mojibake sequences in mobile lib/test/assets', () {
    final hits = <String>[
      ..._scanRoot(Directory('lib')),
      ..._scanRoot(Directory('test')),
      ..._scanRoot(Directory('assets')),
    ];
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('no mojibake sequences in sibling core/backend repos when present', () {
    final siblings = <Directory>[
      Directory('../nadara_core'),
      Directory('../nadara'),
    ];
    final hits = <String>[];
    for (final root in siblings) {
      hits.addAll(_scanRoot(root));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('Home no longer ships garbled bullet literal', () {
    final src = File('lib/ui/screens/home_screen.dart').readAsStringSync();
    expect(src.contains('\u00e2\u20ac\u00a2'), isFalse);
    // Missing-essentials card (the original host of the bug) is gone.
    expect(src.contains('missingEssentialSteps'), isFalse);
    expect(src.contains('_buildMissingStepsCard'), isFalse);
  });
}
