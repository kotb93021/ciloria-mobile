/// Chat v2 entry sources (must match server CHAT_SOURCES).
enum ChatSource {
  home,
  ownedRoutine,
  faceScan,
  productScan,
  dailyTip,
  treatment,
  safetyHub,
  course;

  String get apiValue {
    switch (this) {
      case ChatSource.home:
        return 'home';
      case ChatSource.ownedRoutine:
        return 'owned_routine';
      case ChatSource.faceScan:
        return 'face_scan';
      case ChatSource.productScan:
        return 'product_scan';
      case ChatSource.dailyTip:
        return 'daily_tip';
      case ChatSource.treatment:
        return 'treatment';
      case ChatSource.safetyHub:
        return 'safety_hub';
      case ChatSource.course:
        return 'course';
    }
  }

  static ChatSource fromApi(String? raw) {
    switch ((raw ?? 'home').trim().toLowerCase()) {
      case 'owned_routine':
        return ChatSource.ownedRoutine;
      case 'face_scan':
        return ChatSource.faceScan;
      case 'product_scan':
        return ChatSource.productScan;
      case 'daily_tip':
        return ChatSource.dailyTip;
      case 'treatment':
        return ChatSource.treatment;
      case 'safety_hub':
        return ChatSource.safetyHub;
      case 'course':
        return ChatSource.course;
      default:
        return ChatSource.home;
    }
  }
}

class ChatStatus {
  const ChatStatus({
    required this.allowed,
    required this.tier,
    required this.dailyLimit,
    required this.used,
    required this.remaining,
    required this.resetsAt,
    this.requiredTier,
    this.dayBoundary = 'utc',
    this.greeting,
    this.suggestedQuestions = const [],
    this.greetingContextType,
  });

  final bool allowed;
  final String tier;
  final int dailyLimit;
  final int used;
  final int remaining;
  final DateTime resetsAt;
  final String? requiredTier;
  final String dayBoundary;

  /// PROMPT 34A/B — optional; old backends omit these fields.
  final String? greeting;
  final List<Map<String, String>> suggestedQuestions;
  final String? greetingContextType;

  bool get isFreeLocked =>
      dailyLimit == 0 ||
      tier.toLowerCase() == 'free' ||
      (requiredTier != null && remaining == 0 && !allowed && dailyLimit == 0);

  bool get isExhausted => dailyLimit > 0 && remaining <= 0;

  factory ChatStatus.fromJson(Map<String, dynamic> json) {
    final rawResets = json['resets_at']?.toString() ?? '';
    DateTime resets;
    try {
      resets = DateTime.parse(rawResets).toUtc();
    } catch (_) {
      final now = DateTime.now().toUtc();
      resets = DateTime.utc(now.year, now.month, now.day + 1);
    }
    final rawQs = json['suggested_questions'];
    final questions = <Map<String, String>>[];
    if (rawQs is List) {
      for (final item in rawQs) {
        if (item is! Map) continue;
        final code = (item['code'] ?? '').toString();
        final text = (item['text'] ?? '').toString();
        if (text.isEmpty) continue;
        questions.add({'code': code, 'text': text});
      }
    }
    final greet = json['greeting']?.toString().trim();
    return ChatStatus(
      allowed: json['allowed'] == true,
      tier: (json['tier'] ?? 'free').toString(),
      dailyLimit: (json['daily_limit'] as num?)?.toInt() ?? 0,
      used: (json['used'] as num?)?.toInt() ?? 0,
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
      resetsAt: resets,
      requiredTier: json['required_tier']?.toString(),
      dayBoundary: (json['day_boundary'] ?? 'utc').toString(),
      greeting: (greet == null || greet.isEmpty) ? null : greet,
      suggestedQuestions: questions,
      greetingContextType: json['greeting_context_type']?.toString(),
    );
  }

  ChatStatus copyWith({
    bool? allowed,
    String? tier,
    int? dailyLimit,
    int? used,
    int? remaining,
    DateTime? resetsAt,
    String? requiredTier,
    String? dayBoundary,
    String? greeting,
    List<Map<String, String>>? suggestedQuestions,
    String? greetingContextType,
  }) {
    return ChatStatus(
      allowed: allowed ?? this.allowed,
      tier: tier ?? this.tier,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      used: used ?? this.used,
      remaining: remaining ?? this.remaining,
      resetsAt: resetsAt ?? this.resetsAt,
      requiredTier: requiredTier ?? this.requiredTier,
      dayBoundary: dayBoundary ?? this.dayBoundary,
      greeting: greeting ?? this.greeting,
      suggestedQuestions: suggestedQuestions ?? this.suggestedQuestions,
      greetingContextType: greetingContextType ?? this.greetingContextType,
    );
  }
}

enum ChatSendDelivery {
  /// Confirmed by server / history load.
  sent,

  /// Optimistic local bubble waiting on the network.
  pending,

  /// Network/API failed — keep text; show retry.
  failed,
}

class ChatHistoryMessage {
  const ChatHistoryMessage({
    required this.messageId,
    required this.role,
    required this.text,
    required this.source,
    required this.createdAt,
    this.delivery = ChatSendDelivery.sent,
    this.localId,
  });

  final int messageId;
  final String role;
  final String text;
  final String source;
  final DateTime createdAt;

  /// Client-only delivery state for optimistic user bubbles (PROMPT 44).
  final ChatSendDelivery delivery;

  /// Stable id for optimistic/failed bubbles (not a server message_id).
  final String? localId;

  bool get isUser => role == 'user';
  bool get isFailedSend => isUser && delivery == ChatSendDelivery.failed;
  bool get isPendingSend => isUser && delivery == ChatSendDelivery.pending;

  ChatHistoryMessage copyWith({
    int? messageId,
    ChatSendDelivery? delivery,
    String? text,
  }) {
    return ChatHistoryMessage(
      messageId: messageId ?? this.messageId,
      role: role,
      text: text ?? this.text,
      source: source,
      createdAt: createdAt,
      delivery: delivery ?? this.delivery,
      localId: localId,
    );
  }

  factory ChatHistoryMessage.fromJson(Map<String, dynamic> json) {
    DateTime created;
    try {
      created = DateTime.parse(json['created_at'].toString());
    } catch (_) {
      created = DateTime.now();
    }
    return ChatHistoryMessage(
      messageId: (json['message_id'] as num?)?.toInt() ?? 0,
      role: (json['role'] ?? 'assistant').toString(),
      text: (json['text'] ?? '').toString(),
      source: (json['source'] ?? 'home').toString(),
      createdAt: created,
    );
  }
}

class ChatSendResult {
  const ChatSendResult({
    required this.reply,
    required this.remaining,
    required this.dailyLimit,
    this.messageId,
    this.phase = 'normal',
    this.consumed = true,
    this.kind = 'chat',
    this.messages = const [],
  });

  final String reply;
  final int remaining;
  final int dailyLimit;
  final int? messageId;
  final String phase;
  final bool consumed;
  final String kind;

  /// Additive dual-message payload from the server (m1, m2).
  final List<String> messages;

  factory ChatSendResult.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    final parsed = <String>[];
    if (rawMessages is List) {
      for (final item in rawMessages) {
        final text = item.toString().trim();
        if (text.isNotEmpty) parsed.add(text);
      }
    }
    return ChatSendResult(
      reply: (json['reply'] ?? '').toString(),
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
      dailyLimit: (json['daily_limit'] as num?)?.toInt() ?? 0,
      messageId: (json['message_id'] as num?)?.toInt(),
      phase: (json['phase'] ?? 'normal').toString(),
      consumed: json['consumed'] != false,
      kind: (json['kind'] ?? 'chat').toString(),
      messages: parsed,
    );
  }
}
