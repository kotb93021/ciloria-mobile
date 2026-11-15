// PROMPT 55B — the short personal note on a scan report.
//
// Mirrors nadara_core `lib/services/personal_note.py` and
// `skin_type_labels.py`: the server sends `personal_note`; when it is missing
// (older server / cached row) the client builds the SAME deterministic
// fallback (copy lives in l10n: `scanPersonalNote*`). Standing rules: never
// «آمن» / "safe", never a profession claim, never a skin-type label (a
// mismatch reads «مش متوافق مع بشرتك»), and the sensitivity mode is respected
// — `none` never mentions sensitivity, `specific` names only her own trigger
// groups, `all` may mention gentle care.
//
// "Passed" is the single pass rule (`scan_check.dart` / `isSafe`) — this file
// never decides pass/fail on its own.
import '../l10n/app_localizations.dart';
import '../models/scan_analysis_result.dart';

const int kPersonalNoteMaxLength = 280;
const int _maxIngredientChars = 60;

String _cleanIngredient(String raw) {
  var text = raw.replaceAll(RegExp(r'[\r\n{}]+'), ' ').trim();
  text = text.replaceAll(RegExp(r'\s+'), ' ');
  if (text.length > _maxIngredientChars) {
    text = text
        .substring(0, _maxIngredientChars)
        .replaceAll(RegExp(r'[ ,;]+$'), '');
  }
  return text;
}

/// Deterministic note — always valid for every mode it can be produced in.
String fallbackPersonalNote(
  AppLocalizations l10n, {
  required bool passed,
  String ingredient = '',
  bool personalTrigger = false,
}) {
  if (passed) return l10n.scanPersonalNotePassed;
  final name = _cleanIngredient(ingredient);
  if (name.isEmpty) return l10n.scanPersonalNoteOtherNoIngredient;
  return personalTrigger
      ? l10n.scanPersonalNoteTrigger(name)
      : l10n.scanPersonalNoteOther(name);
}

/// The note shown on the report: the server's `personal_note` when present,
/// else the client fallback built from the same facts the server uses.
///
/// [ScanAnalysisResult.isSafe] is the single pass rule; a personal trigger
/// match (server returns them only in `specific` mode) selects the
/// «you told us … bothers it» variant.
String personalNoteFor(ScanAnalysisResult result, AppLocalizations l10n) {
  final fromServer = result.personalNote.trim();
  if (fromServer.isNotEmpty) {
    return neutralizeSkinTypeLabels(fromServer, arabic: l10n.isArabic);
  }
  if (result.isSafe) {
    return fallbackPersonalNote(l10n, passed: true);
  }
  final matches = result.personalTriggerMatches
      .where((m) => m.ingredient.trim().isNotEmpty)
      .toList();
  if (matches.isNotEmpty) {
    return fallbackPersonalNote(
      l10n,
      passed: false,
      ingredient: matches.first.ingredient,
      personalTrigger: true,
    );
  }
  final flagged = result.harmfulIngredients
      .map((h) => h.name)
      .firstWhere((n) => n.trim().isNotEmpty, orElse: () => '');
  return fallbackPersonalNote(l10n, passed: false, ingredient: flagged);
}

// --- banned wording / mode guards (mirror of core `validate_personal_note`) ---

final RegExp _enSafe = RegExp(
  r'\b(?:un)?safe(?:ly|ty|st|r)?\b',
  caseSensitive: false,
);
// Checked on Arabic-normalized text (ة→ه, أ→ا) so آمن / آمنة / امن all hit.
final RegExp _arSafe = RegExp(
  r'(?<![\u0600-\u06FF])(?:ال)?(?:امن|امنه|امنين|امنات)(?![\u0600-\u06FF])',
);
// Detector regexes (not user copy).
final RegExp _enProfession = RegExp(
  r'\b(?:pharmac\w*|dermatolog\w*|doctor\w*|physician\w*|nurse\w*|expert\w*|'
  r'clinician\w*|clinical\w*|medical\w*|diagnos\w*|prescrib\w*)\b',
  caseSensitive: false,
);
final RegExp _arProfession = RegExp(
  r'(?:صيدل|طبيب|دكتور|اخصائي|أخصائي|استشاري|اكلينيك|إكلينيك)\S*',
);

final RegExp _sensitivityWords = RegExp(
  r'\bsensitiv\w*|\btrigger\w*|حساس\S*',
  caseSensitive: false,
);
final RegExp _botherWords = RegExp(
  r'\bbother\w*|بيضايق\S*|بتضايق\S*|يضايق\S*|تضايق\S*|بيزعج\S*',
  caseSensitive: false,
);
final RegExp _sensitivityOnly = RegExp(
  r'\bsensitiv\w*|حساس\S*',
  caseSensitive: false,
);

const String _arWord = r'(?<![\u0600-\u06FF])';
const String _arEnd = r'(?![\u0600-\u06FF])';
final Map<String, RegExp> _groupNeedles = {
  'fragrance': RegExp(
    r'\b(?:fragrance|parfum|perfume)\b|' + _arWord + r'(?:ال)?عطور?' + _arEnd,
    caseSensitive: false,
  ),
  'vitamin_c': RegExp(
    r'\bvitamin\s*c\b|فيتامين\s*(?:c|C|سي)',
    caseSensitive: false,
  ),
  'retinoids': RegExp(r'\bretin\w*|ريتينول|ريتينويد', caseSensitive: false),
  'acids': RegExp(
    r'\bexfoliating\s+acids?\b|\b(?:aha|bha)s?\b|أحماض|احماض',
    caseSensitive: false,
  ),
  'essential_oils': RegExp(
    r'\bessential\s+oils?\b|(?:ال)?زيوت\s+(?:ال)?عطرية',
    caseSensitive: false,
  ),
};

String _normalizeAr(String text) => text
    .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp(r'[آأإ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

String _normMode(String? mode) {
  final m = (mode ?? 'none').trim().toLowerCase();
  return const {'none', 'all', 'specific'}.contains(m) ? m : 'none';
}

/// True for «آمن»/"safe" wording or any profession claim.
bool hasBannedWording(String text) {
  if (text.isEmpty) return false;
  if (_enSafe.hasMatch(text) || _enProfession.hasMatch(text)) return true;
  if (_arProfession.hasMatch(text)) return true;
  return _arSafe.hasMatch(_normalizeAr(text));
}

/// True when [text] may be shown as a personal note for [mode] / [triggers].
bool validatePersonalNote(
  String text, {
  String mode = 'none',
  Iterable<String> triggers = const [],
}) {
  final note = text.trim();
  if (note.isEmpty || note.length > kPersonalNoteMaxLength) return false;
  if (hasBannedWording(note)) return false;
  if (containsSkinTypeLabel(note)) return false;
  switch (_normMode(mode)) {
    case 'none':
      if (_sensitivityWords.hasMatch(note) || _botherWords.hasMatch(note)) {
        return false;
      }
    case 'all':
      // Gentle care may be mentioned; "you told us X bothers it" may not.
      if (_botherWords.hasMatch(note)) return false;
    default: // specific
      if (_sensitivityOnly.hasMatch(note)) return false;
      final mine = triggers.map((t) => t.trim().toLowerCase()).toSet();
      for (final entry in _groupNeedles.entries) {
        if (mine.contains(entry.key)) continue;
        if (entry.value.hasMatch(note)) return false;
      }
  }
  return true;
}

// --- skin-type label neutralizer (mirror of core `skin_type_labels.py`) ------

const String _enLabel = r'(?:oily|dry|combination|combo|normal|sensitive)';
const String _enLabels =
    _enLabel + r'(?:\s*(?:/|,|&|and|or)\s*' + _enLabel + r')*';
const String _enSkin = r'(?:' + _enLabels + r')[\s-]+skin(?:[\s-]+types?)?\b';
const String _enArt = r'(?:(?:an?|the|your|her)\s+)?';

const String _enPositiveAdj =
    r'(?:suitable|suited|well[- ]suited|ideal|good|great|right|appropriate|'
    r'perfect|fine|okay|ok|designed|formulated|made|meant|best|recommended)';
const String _enNegativeAdj =
    r'(?:not\s+(?:suitable|suited|ideal|good|right|appropriate|recommended)|'
    r'unsuitable|unsuited|inappropriate|too\s+(?:heavy|harsh|rich|strong|drying))';

const Map<String, String> _enVerbPrefix = {
  'looks': 'looks like a match',
  'look': 'look like a match',
  'seems': 'seems like a match',
  'seem': 'seem like a match',
  'appears': 'appears to be a match',
  'appear': 'appear to be a match',
  'is': 'is a match',
  'are': 'are a match',
  'be': 'be a match',
  'may be': 'may be a match',
  'might be': 'might be a match',
  'could be': 'could be a match',
};

final String _enVerbs =
    (_enVerbPrefix.keys.toList()..sort((a, b) => b.length.compareTo(a.length)))
        .map(RegExp.escape)
        .join('|');

final RegExp _enNegRe = RegExp(
  r'\b(?:(?:' +
      _enVerbs +
      r')\s+)?' +
      _enNegativeAdj +
      r'\s+for\s+' +
      _enArt +
      _enSkin,
  caseSensitive: false,
);
final RegExp _enPosRe = RegExp(
  r'\b(?<verb>' +
      _enVerbs +
      r')\s+' +
      _enPositiveAdj +
      r'\s+for\s+' +
      _enArt +
      _enSkin,
  caseSensitive: false,
);
final RegExp _enPosBareRe = RegExp(
  r'\b' + _enPositiveAdj + r'\s+for\s+' + _enArt + _enSkin,
  caseSensitive: false,
);
final RegExp _enPeopleRe = RegExp(
  [
    r'\b(?<prep>for|on|to)\s+(?:people|those|anyone|users|women|someone|',
    r'folks|everyone)\s+with\s+',
    _enSkin,
  ].join(),
  caseSensitive: false,
);
final RegExp _enPrepRe = RegExp(
  r'\b(?<prep>for|on|to|with|of|in)\s+' + _enArt + _enSkin,
  caseSensitive: false,
);
final RegExp _enBareRe = RegExp(r'\b' + _enArt + _enSkin, caseSensitive: false);

const String _arLabel =
    r'(?:دهنية|دهني|جافة|جاف|مختلطة|مختلط|مركبة|مركب|عادية|عادي|حساسة|حساس)';
const String _arLabels =
    r'(?:ال)?' +
    _arLabel +
    r'(?:\s*(?:/|،|,)?\s*(?:و|أو|او)?\s*(?:ال)?' +
    _arLabel +
    r')*';
final RegExp _arSkinRe = RegExp(
  [
    r'(?<![\u0600-\u06FF])(?<cl>[وف]?)(?<pre>لل|ل|بال|ب|ال)?',
    r'بشر(?:ة|ت[كي])[\u064B-\u0652]*\s+',
    _arLabels,
    r'(?![\u0600-\u06FF])',
  ].join(),
);
const Map<String, String> _arPreMap = {
  'لل': 'ل',
  'ل': 'ل',
  'بال': 'ب',
  'ب': 'ب',
  'ال': '',
};
final RegExp _sentenceStart = RegExp(r'(?:^|[.!?؟\n])\s*$');

String? _group(Match m, String name) => (m as RegExpMatch).namedGroup(name);

String _cap(String phrase, String text, int start) {
  if (_sentenceStart.hasMatch(text.substring(0, start))) {
    return phrase.substring(0, 1).toUpperCase() + phrase.substring(1);
  }
  return phrase;
}

String _neutralizeEn(String input) {
  var text = input;
  text = text.replaceAllMapped(
    _enNegRe,
    (m) => _cap("isn't a match for your skin", m.input, m.start),
  );
  text = text.replaceAllMapped(_enPosRe, (m) {
    final verb = (_group(m, 'verb') ?? '').trim().toLowerCase();
    final phrase = '${_enVerbPrefix[verb] ?? 'is a match'} for your skin';
    return _cap(phrase, m.input, m.start);
  });
  text = text.replaceAllMapped(
    _enPosBareRe,
    (m) => _cap('a match for your skin', m.input, m.start),
  );
  text = text.replaceAllMapped(
    _enPeopleRe,
    (m) => '${(_group(m, 'prep') ?? '').toLowerCase()} your skin',
  );
  text = text.replaceAllMapped(
    _enPrepRe,
    (m) => '${(_group(m, 'prep') ?? '').toLowerCase()} your skin',
  );
  text = text.replaceAllMapped(
    _enBareRe,
    (m) => _cap('your skin', m.input, m.start),
  );
  return text;
}

String _neutralizeAr(String text) => text.replaceAllMapped(_arSkinRe, (m) {
  final cl = _group(m, 'cl') ?? '';
  final pre = _arPreMap[_group(m, 'pre') ?? ''] ?? '';
  return '$cl$pre'
      'بشرتك';
});

/// Replace skin-type labels in report PROSE with "your skin" / «بشرتك».
/// Never call this on product names, brands or ingredient names.
String neutralizeSkinTypeLabels(String text, {required bool arabic}) {
  if (text.isEmpty) return text;
  return arabic
      ? _neutralizeEn(_neutralizeAr(text))
      : _neutralizeAr(_neutralizeEn(text));
}

/// True when prose still carries a skin-type label (EN or AR).
bool containsSkinTypeLabel(String text) {
  if (text.isEmpty) return false;
  return _enBareRe.hasMatch(text) || _arSkinRe.hasMatch(text);
}
