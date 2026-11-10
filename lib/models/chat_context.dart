import 'chat_models.dart';

/// Feature context the chat is grounded on (PROMPT 34B).
///
/// Pure data — builders live in [chat_context_builders.dart].
enum ChatContextKind {
  none,
  productScan,
  faceScan,
  ownedRoutine,
  safetyHub,
  dailyTip,
  course,
}

/// Compact, size-capped payload sent with chat requests.
///
/// [id] is only set when the backend needs a scan/face row ownership check.
/// Display [label] is for the context chip; never logged as free-form prose
/// beyond the capped fields.
class ChatContext {
  const ChatContext({
    required this.kind,
    this.id,
    this.label = '',
    this.clientContext = const {},
    this.sourceExists = true,
  });

  static const ChatContext none = ChatContext(kind: ChatContextKind.none);

  final ChatContextKind kind;

  /// Server row id for product_scan / face_scan when known.
  final int? id;

  /// Chip label (product name, "face scan", …) — already sanitized/capped.
  final String label;

  /// Whitelisted client hints (routine_result, hub_status, tip_text, …).
  final Map<String, dynamic> clientContext;

  /// When false, chat falls back to general (source deleted).
  final bool sourceExists;

  bool get isGrounded =>
      kind != ChatContextKind.none && sourceExists;

  ChatSource get chatSource {
    switch (kind) {
      case ChatContextKind.productScan:
        return ChatSource.productScan;
      case ChatContextKind.faceScan:
        return ChatSource.faceScan;
      case ChatContextKind.ownedRoutine:
        return ChatSource.ownedRoutine;
      case ChatContextKind.safetyHub:
        return ChatSource.safetyHub;
      case ChatContextKind.dailyTip:
        return ChatSource.dailyTip;
      case ChatContextKind.course:
        return ChatSource.course;
      case ChatContextKind.none:
        return ChatSource.home;
    }
  }

  /// Additive `context` object for POST /chat/messages. Null when none.
  Map<String, dynamic>? toApiContext() {
    if (!isGrounded) return null;
    final map = <String, dynamic>{'type': apiType};
    if (id != null && id! > 0) {
      map['id'] = id;
    }
    return map;
  }

  /// Additive `client_context` when non-empty. Null when nothing to send.
  Map<String, dynamic>? toClientContextPayload() {
    if (!isGrounded || clientContext.isEmpty) return null;
    return Map<String, dynamic>.from(clientContext);
  }

  String get apiType {
    switch (kind) {
      case ChatContextKind.productScan:
        return 'product_scan';
      case ChatContextKind.faceScan:
        return 'face_scan';
      case ChatContextKind.ownedRoutine:
        return 'owned_routine';
      case ChatContextKind.safetyHub:
        return 'safety_hub';
      case ChatContextKind.dailyTip:
        return 'daily_tip';
      case ChatContextKind.course:
        return 'course';
      case ChatContextKind.none:
        return 'home';
    }
  }

  ChatContext cleared() => ChatContext.none;

  ChatContext copyWith({
    ChatContextKind? kind,
    int? id,
    String? label,
    Map<String, dynamic>? clientContext,
    bool? sourceExists,
    bool clearId = false,
  }) {
    return ChatContext(
      kind: kind ?? this.kind,
      id: clearId ? null : (id ?? this.id),
      label: label ?? this.label,
      clientContext: clientContext ?? this.clientContext,
      sourceExists: sourceExists ?? this.sourceExists,
    );
  }
}

/// Optional greeting payload from GET /chat/status (34A). All fields optional.
class ChatGreeting {
  const ChatGreeting({
    required this.text,
    this.suggestedQuestions = const [],
    this.fromServer = false,
  });

  final String text;
  final List<ChatSuggestedQuestion> suggestedQuestions;
  final bool fromServer;
}

class ChatSuggestedQuestion {
  const ChatSuggestedQuestion({
    required this.code,
    required this.text,
  });

  final String code;
  final String text;

  factory ChatSuggestedQuestion.fromJson(Map<String, dynamic> json) {
    return ChatSuggestedQuestion(
      code: (json['code'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
    );
  }
}
