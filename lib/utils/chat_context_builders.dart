import '../models/care_course.dart';
import '../models/chat_context.dart';
import '../utils/routine_safety_status.dart';

/// Size caps for client_context / chip labels (PROMPT 34B).
const int kChatContextNameMax = 80;
const int kChatContextTipMax = 240;
const int kChatContextMaxNames = 8;
const int kChatContextMaxSuspects = 5;

String sanitizeChatLabel(String? raw, {int maxLen = kChatContextNameMax}) {
  if (raw == null) return '';
  var text = raw
      .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]'), '')
      .replaceAll('\r', ' ')
      .replaceAll('\n', ' ')
      .replaceAll('\t', ' ');
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.length > maxLen) {
    text = text.substring(0, maxLen).trimRight();
  }
  return text;
}

List<String> _capNames(Iterable<String> raw, {int max = kChatContextMaxNames}) {
  final out = <String>[];
  final seen = <String>{};
  for (final item in raw) {
    final cleaned = sanitizeChatLabel(item);
    if (cleaned.isEmpty) continue;
    final key = cleaned.toLowerCase();
    if (seen.contains(key)) continue;
    seen.add(key);
    out.add(cleaned);
    if (out.length >= max) break;
  }
  return out;
}

ChatContext buildProductScanChatContext({
  required int scanId,
  String productName = '',
}) {
  if (scanId <= 0) {
    return ChatContext.none;
  }
  final label = sanitizeChatLabel(productName);
  return ChatContext(
    kind: ChatContextKind.productScan,
    id: scanId,
    label: label.isEmpty ? 'product' : label,
  );
}

ChatContext buildFaceScanChatContext({
  required int faceScanId,
}) {
  if (faceScanId <= 0) {
    return ChatContext.none;
  }
  return ChatContext(
    kind: ChatContextKind.faceScan,
    id: faceScanId,
    label: 'face scan',
  );
}

/// Compact summary of the routine result she just saw (names only).
ChatContext buildOwnedRoutineChatContext({
  List<String> missingKeys = const [],
  List<String> eligibleNames = const [],
}) {
  final missing = _capNames(missingKeys);
  final eligible = _capNames(eligibleNames);
  return ChatContext(
    kind: ChatContextKind.ownedRoutine,
    label: 'routine',
    clientContext: {
      'routine_result': {
        'missing': missing,
        'eligible_names': eligible,
      },
    },
  );
}

String hubStatusApiValue(RoutineSafetyChipState state) {
  switch (state) {
    case RoutineSafetyChipState.grey:
      return 'need_more_products';
    case RoutineSafetyChipState.calm:
      return 'calm';
    case RoutineSafetyChipState.amber:
      return 'needs_attention';
    case RoutineSafetyChipState.amberRed:
      return 'irritation_attention';
  }
}

ChatContext buildSafetyHubChatContext({
  required RoutineSafetyChipState status,
  List<String> suspectNames = const [],
  int coverageChecked = 0,
  int coverageTotal = 0,
}) {
  final suspects = _capNames(suspectNames, max: kChatContextMaxSuspects);
  // Backend whitelist has no `coverage` key — encode as window hint.
  final window = coverageTotal > 0
      ? 'hub_${coverageChecked}_of_$coverageTotal'
      : 'hub';
  return ChatContext(
    kind: ChatContextKind.safetyHub,
    label: 'routine safety hub',
    clientContext: {
      'hub_status': hubStatusApiValue(status),
      'suspect_names': suspects,
      'window': window,
    },
  );
}

ChatContext buildDailyTipChatContext({
  required String tipText,
}) {
  final tip = sanitizeChatLabel(tipText, maxLen: kChatContextTipMax);
  if (tip.isEmpty) return ChatContext.none;
  return ChatContext(
    kind: ChatContextKind.dailyTip,
    label: 'daily tip',
    clientContext: {'tip_text': tip},
  );
}

ChatContext buildCareCourseChatContext({
  required CareCourse course,
}) {
  final goals = _capNames(
    course.focusAreas
        .map((e) => e.displayConcern)
        .where((e) => e.isNotEmpty)
        .toList(),
  );
  final label = sanitizeChatLabel(course.title);
  return ChatContext(
    kind: ChatContextKind.course,
    id: course.id > 0 ? course.id : null,
    label: label.isEmpty ? 'care course' : label,
    clientContext: {
      'course_kind': course.kind.name,
      'week': course.currentWeek,
      'day': course.currentDay,
      'duration_weeks': course.durationWeeks,
      'duration_days': course.durationDays,
      'goals': goals,
      // Display labels only — never raw category codes in chat context text.
      'focus_categories': course.focusAreas
          .map((e) => e.displayCategory)
          .where((e) => e.isNotEmpty)
          .toList(),
    },
  );
}

/// Build the JSON body fragments a chat send should include.
Map<String, dynamic> chatRequestContextFields(ChatContext context) {
  final out = <String, dynamic>{};
  final ctx = context.toApiContext();
  if (ctx != null) {
    out['context'] = ctx;
  }
  final client = context.toClientContextPayload();
  if (client != null) {
    out['client_context'] = client;
  }
  // Legacy field kept for older backends when we have a scan/face id.
  if (context.id != null && context.id! > 0) {
    out['context_id'] = context.id;
  }
  return out;
}
