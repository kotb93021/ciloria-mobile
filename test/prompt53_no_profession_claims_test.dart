import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// PROMPT 53 — neither the app nor Ciloria claims a profession.
///
/// Every l10n literal is checked for profession words; hits are only allowed
/// for keys listed below, each a referral to a professional (with a reason).
/// Separately, no literal and no server string in the contract fixtures may
/// *claim* a profession («كصيدلانية», "as a pharmacist", «قرار الصيدلانية"…).
final _professionWord = RegExp(
  r'pharmacist|pharmacy|doctor|dermatologist|physician|\bnurse\b|'
  r'صيدل|دكتور|طبيب|أخصائي|اخصائي|ممرض|استشاري',
  caseSensitive: false,
);

final _professionClaim = RegExp(
  r"\b(as an?|i am an?|i'm an?|your)\s+(pharmacist|doctor|dermatologist|physician|nurse)\b|"
  r'pharmacist(\x27s)?\s+(verdict|note|advice|opinion)|'
  r'(^|[\s«"(،,])ك(صيدلاني|طبيب|دكتور|أخصائي|اخصائي|ممرض)[ةه]?|'
  r'(أنا|انا)\s+(صيدلاني|طبيب|دكتور|أخصائي|اخصائي|ممرض)|'
  r'قرار\s+ال(صيدلاني|طبيب|دكتور)',
  caseSensitive: false,
);

const Map<String, String> _allowlist = {
  'comfortAckIrritated': 'referral: "see a dermatologist" if irritation persists',
  'irritationGuidanceNotDiagnosis': 'referral: not a substitute for a dermatologist',
  'irritationGuidanceRedFlags': 'referral: red-flag signs → see a dermatologist',
  'chatMedicalDisclaimer': 'referral: Ciloria is not a replacement for a doctor',
  'conflictGuidanceFooter': 'referral: not a substitute for a dermatologist',
};

Map<String, List<String>> _l10nLiterals() {
  final lines = File('lib/l10n/app_localizations.dart').readAsLinesSync();
  final keyRe = RegExp(r'^\s*(?:String|List<String>)\s+(?:get\s+)?(\w+)');
  final literalRe = RegExp(r'''('([^'\\]|\\.)*')|("([^"\\]|\\.)*")''');
  var key = '<top>';
  final out = <String, List<String>>{};
  for (final line in lines) {
    if (line.trimLeft().startsWith('//')) continue;
    final k = keyRe.firstMatch(line);
    if (k != null) key = k.group(1)!;
    for (final lit in literalRe.allMatches(line)) {
      out.putIfAbsent(key, () => []).add(lit.group(0)!);
    }
  }
  return out;
}

Iterable<String> _strings(Object? node) sync* {
  if (node is String) {
    yield node;
  } else if (node is Map) {
    for (final v in node.values) {
      yield* _strings(v);
    }
  } else if (node is List) {
    for (final v in node) {
      yield* _strings(v);
    }
  }
}

void main() {
  test('l10n: profession words only in allowlisted referral keys', () {
    final unexpected = <String, List<String>>{};
    _l10nLiterals().forEach((key, lits) {
      final hits = lits.where(_professionWord.hasMatch).toList();
      if (hits.isNotEmpty && !_allowlist.containsKey(key)) {
        unexpected[key] = hits;
      }
    });
    expect(unexpected, isEmpty);
  });

  test('l10n: allowlist entries are still needed (no stale entries)', () {
    final lits = _l10nLiterals();
    for (final key in _allowlist.keys) {
      expect(
        (lits[key] ?? const []).any(_professionWord.hasMatch),
        isTrue,
        reason: 'stale allowlist: $key',
      );
    }
  });

  test('l10n: no literal claims a profession (allowlist included)', () {
    final claims = <String, List<String>>{};
    _l10nLiterals().forEach((key, lits) {
      final hits = lits.where(_professionClaim.hasMatch).toList();
      if (hits.isNotEmpty) claims[key] = hits;
    });
    expect(claims, isEmpty);
  });

  test('server strings (contract fixtures) never claim a profession', () {
    final dir = Directory('test/fixtures/contract');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(files, isNotEmpty);
    final claims = <String>[];
    for (final f in files) {
      final json = jsonDecode(f.readAsStringSync());
      for (final s in _strings(json)) {
        if (_professionClaim.hasMatch(s)) {
          claims.add('${f.uri.pathSegments.last}: $s');
        }
      }
    }
    expect(claims, isEmpty);
  });

  test('claim pattern catches claims and lets referrals through', () {
    for (final claim in [
      'كصيدلانية أنصحك تستخدمي مرطب خفيف.',
      'أنا دكتورة وبقولك',
      'قرار الصيدلانية',
      'As a pharmacist, I suggest',
      'Pharmacist verdict',
    ]) {
      expect(_professionClaim.hasMatch(claim), isTrue, reason: claim);
    }
    for (final referral in [
      'ابحثي عن أقرب عيادة جلدية',
      'Find a nearby dermatology clinic',
      'اسألي الصيدلي قبل ما تغيّري الجرعة.',
      'see a dermatologist',
      'ده مش تشخيص طبي، ومش بديل لزيارة دكتورة جلدية.',
    ]) {
      expect(_professionClaim.hasMatch(referral), isFalse, reason: referral);
    }
  });
}
