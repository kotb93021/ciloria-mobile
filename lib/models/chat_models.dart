/// Chat v2 entry sources (must match server CHAT_SOURCES).
enum ChatSource {
  home,
  ownedRoutine,
  faceScan,
  productScan,
  dailyTip,
  treatment;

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
  });

  final bool allowed;
  final String tier;
  final int dailyLimit;
  final int used;
  final int remaining;
  final DateTime resetsAt;
  final String? requiredTier;
  final String dayBoundary;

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
    return ChatStatus(
      allowed: json['allowed'] == true,
      tier: (json['tier'] ?? 'free').toString(),
      dailyLimit: (json['daily_limit'] as num?)?.toInt() ?? 0,
      used: (json['used'] as num?)?.toInt() ?? 0,
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
      resetsAt: resets,
      requiredTier: json['required_tier']?.toString(),
      dayBoundary: (json['day_boundary'] ?? 'utc').toString(),
    );
  }
}

class ChatHistoryMessage {
  const ChatHistoryMessage({
    required this.messageId,
    required this.role,
    required this.text,
    required this.source,
    required this.createdAt,
  });

  final int messageId;
  final String role;
  final String text;
  final String source;
  final DateTime createdAt;

  bool get isUser => role == 'user';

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
  });

  final String reply;
  final int remaining;
  final int dailyLimit;
  final int? messageId;
  final String phase;
  final bool consumed;
  final String kind;

  factory ChatSendResult.fromJson(Map<String, dynamic> json) {
    return ChatSendResult(
      reply: (json['reply'] ?? '').toString(),
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
      dailyLimit: (json['daily_limit'] as num?)?.toInt() ?? 0,
      messageId: (json['message_id'] as num?)?.toInt(),
      phase: (json['phase'] ?? 'normal').toString(),
      consumed: json['consumed'] != false,
      kind: (json['kind'] ?? 'chat').toString(),
    );
  }
}
