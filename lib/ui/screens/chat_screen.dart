import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/chat_context.dart';
import '../../models/chat_models.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/chat_typing_policy.dart';
import '../theme.dart';
import '../widgets/ciloria_typing_indicator.dart';
import 'subscription_screen.dart';

/// Opens the grounded source (scan report, routine, hub). Return false if gone.
typedef ChatContextSourceOpener = Future<bool> Function();

/// Ciloria AI chat v2 — quota-aware composer with soft Free / exhausted gates.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.source = ChatSource.home,
    this.contextId,
    this.chatContext = ChatContext.none,
    this.onOpenContextSource,
    this.apiService,
    this.initialStatus,
    this.initialMessages,
    this.initialComposerText,
    this.initialGreeting,
    this.initialSuggestions,
  });

  final ChatSource source;
  final int? contextId;

  /// PROMPT 34B — grounded feature context (may be cleared by the chip ×).
  final ChatContext chatContext;

  /// Tap the context chip → open source. False ⇒ drop to general chat.
  final ChatContextSourceOpener? onOpenContextSource;

  final ApiService? apiService;

  /// Test / preview overrides (skip network when set).
  final ChatStatus? initialStatus;
  final List<ChatHistoryMessage>? initialMessages;

  /// Prefills the composer (editable). Never auto-sends.
  final String? initialComposerText;

  /// Test seam — skip status fetch greeting when set with [initialStatus].
  final String? initialGreeting;
  final List<String>? initialSuggestions;

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

@visibleForTesting
class ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  late final ApiService _api;

  ChatStatus? _status;
  final List<ChatHistoryMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _showTyping = false;
  bool _showSlowHint = false;
  String? _bannerError;
  /// Soft gates from send errors — do not mutate quota counters.
  bool _errorForceLocked = false;
  bool _errorForceExhausted = false;
  Timer? _slowHintTimer;
  Timer? _minVisibleTimer;
  Timer? _betweenMessagesTimer;
  Completer<void>? _minVisibleCompleter;

  /// PROMPT 55C — m2 waiting to appear after the between-messages pause.
  String? _pendingM2;
  int? _pendingM2MessageId;

  late ChatContext _activeContext;
  String? _greetingText;
  List<String> _suggestionTexts = const [];

  ChatSource get _effectiveSource {
    if (_activeContext.isGrounded) {
      return _activeContext.chatSource;
    }
    return widget.source;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _api = widget.apiService ?? ApiService();
    _activeContext = widget.chatContext.sourceExists
        ? widget.chatContext
        : ChatContext.none;
    // Legacy: source + contextId without ChatContext.
    if (!_activeContext.isGrounded &&
        widget.contextId != null &&
        widget.contextId! > 0) {
      if (widget.source == ChatSource.productScan) {
        _activeContext = ChatContext(
          kind: ChatContextKind.productScan,
          id: widget.contextId,
          label: '',
        );
      } else if (widget.source == ChatSource.faceScan ||
          widget.source == ChatSource.treatment) {
        _activeContext = ChatContext(
          kind: ChatContextKind.faceScan,
          id: widget.contextId,
          label: '',
        );
      } else if (widget.source == ChatSource.course) {
        _activeContext = ChatContext(
          kind: ChatContextKind.course,
          id: widget.contextId,
          label: '',
        );
      }
    }
    final draft = (widget.initialComposerText ?? '').trim();
    if (draft.isNotEmpty) {
      _composer.text = draft;
      _composer.selection = TextSelection.collapsed(offset: draft.length);
    }
    if (widget.initialStatus != null) {
      _status = widget.initialStatus;
      _messages.addAll(widget.initialMessages ?? const []);
      _greetingText = widget.initialGreeting;
      _suggestionTexts = widget.initialSuggestions ?? const [];
      if (_greetingText == null || _suggestionTexts.isEmpty) {
        // Resolve local fallback after first frame (needs l10n).
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _applyGreetingFallbackIfNeeded();
        });
      }
      _loading = false;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    }
  }

  void _applyGreetingFallbackIfNeeded() {
    final l10n = context.l10n;
    final source = _effectiveSource.apiValue;
    final label = _chipLabel(l10n);
    setState(() {
      _greetingText ??= l10n.chatContextGreetingFallback(source, label);
      if (_suggestionTexts.isEmpty) {
        _suggestionTexts = l10n.chatSuggestedQuestions(source);
      }
    });
  }

  String _chipLabel(AppLocalizations l10n) {
    if (!_activeContext.isGrounded) return '';
    final raw = _activeContext.label.trim();
    switch (_activeContext.kind) {
      case ChatContextKind.productScan:
        return raw.isEmpty ? l10n.chatContextProductFallbackLabel : raw;
      case ChatContextKind.faceScan:
        return l10n.chatContextFaceScanLabel;
      case ChatContextKind.ownedRoutine:
        return l10n.chatContextRoutineLabel;
      case ChatContextKind.safetyHub:
        return l10n.chatContextSafetyHubLabel;
      case ChatContextKind.dailyTip:
        return l10n.chatContextDailyTipLabel;
      case ChatContextKind.course:
        return raw.isEmpty ? l10n.careCourseScreenTitle : raw;
      case ChatContextKind.none:
        return '';
    }
  }

  void _clearContext() {
    setState(() => _activeContext = ChatContext.none);
    _applyGreetingFallbackIfNeeded();
  }

  Future<void> _openContextSource() async {
    final opener = widget.onOpenContextSource;
    if (opener == null) return;
    final ok = await opener();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _activeContext = ChatContext.none;
      });
      _applyGreetingFallbackIfNeeded();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelTypingTimers();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _flushPendingM2();
    }
  }

  void _cancelTypingTimers() {
    _slowHintTimer?.cancel();
    _slowHintTimer = null;
    _minVisibleTimer?.cancel();
    _minVisibleTimer = null;
    _betweenMessagesTimer?.cancel();
    _betweenMessagesTimer = null;
    final min = _minVisibleCompleter;
    _minVisibleCompleter = null;
    if (min != null && !min.isCompleted) {
      min.complete();
    }
  }

  void _flushPendingM2() {
    final pending = (_pendingM2 ?? '').trim();
    if (pending.isEmpty) return;
    final id = _pendingM2MessageId;
    _pendingM2 = null;
    _pendingM2MessageId = null;
    _betweenMessagesTimer?.cancel();
    _betweenMessagesTimer = null;
    if (!mounted) return;
    setState(() {
      _showTyping = false;
      _showSlowHint = false;
      _sending = false;
      _messages.add(
        ChatHistoryMessage(
          messageId: id ?? 0,
          role: 'assistant',
          text: pending,
          source: _effectiveSource.apiValue,
          createdAt: DateTime.now(),
        ),
      );
    });
    _scrollToEnd();
  }

  void _beginTypingWait() {
    _cancelTypingTimers();
    final minCompleter = Completer<void>();
    _minVisibleCompleter = minCompleter;
    _minVisibleTimer = Timer(ChatTypingPolicy.minVisible, () {
      if (!minCompleter.isCompleted) {
        minCompleter.complete();
      }
    });
    _slowHintTimer = Timer(ChatTypingPolicy.slowHintAfter, () {
      if (!mounted || !_showTyping) return;
      setState(() => _showSlowHint = true);
    });
  }

  Future<void> _awaitMinVisibleIfNeeded({required bool isCrisis}) async {
    if (isCrisis) {
      _minVisibleTimer?.cancel();
      _minVisibleTimer = null;
      final min = _minVisibleCompleter;
      _minVisibleCompleter = null;
      if (min != null && !min.isCompleted) {
        min.complete();
      }
      return;
    }
    final min = _minVisibleCompleter;
    if (min == null) return;
    await min.future;
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final languageCode = context.l10n.locale.languageCode;
    if (token == null) {
      setState(() {
        _loading = false;
        _bannerError = context.l10n.sessionExpired;
      });
      return;
    }
    try {
      final grounded = _activeContext.isGrounded;
      final statusJson = await _api.fetchChatStatus(
        token: token,
        languageCode: languageCode,
        contextType: grounded ? _activeContext.apiType : null,
        contextId: grounded ? _activeContext.id : null,
      );
      final histJson = await _api.fetchChatHistory(
        token: token,
        languageCode: languageCode,
      );
      if (!mounted) return;
      final status = ChatStatus.fromJson(statusJson);
      final serverGreeting = status.greeting;
      final serverQs = status.suggestedQuestions
          .map((e) => e['text'] ?? '')
          .where((t) => t.trim().isNotEmpty)
          .toList();
      final l10n = context.l10n;
      final sourceApi = _effectiveSource.apiValue;
      final label = _chipLabel(l10n);
      setState(() {
        _status = status;
        _messages
          ..clear()
          ..addAll(histJson.map(ChatHistoryMessage.fromJson));
        _greetingText = (serverGreeting != null && serverGreeting.isNotEmpty)
            ? serverGreeting
            : l10n.chatContextGreetingFallback(sourceApi, label);
        _suggestionTexts = serverQs.isNotEmpty
            ? serverQs
            : l10n.chatSuggestedQuestions(sourceApi);
        _loading = false;
        _bannerError = null;
      });
      _scrollToEnd();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _bannerError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _bannerError = context.l10n.chatStatusError;
      });
    }
  }

  Future<void> _refreshStatusOnly() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    try {
      final statusJson = await _api.fetchChatStatus(
        token: token,
        languageCode: context.l10n.locale.languageCode,
      );
      if (!mounted) return;
      setState(() => _status = ChatStatus.fromJson(statusJson));
    } catch (_) {
      // Keep previous counter on soft refresh failure.
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void _fillComposer(String text) {
    _composer.text = text;
    _composer.selection = TextSelection.collapsed(offset: text.length);
    setState(() {});
  }

  String _formatLocalReset(DateTime utc) {
    final local = utc.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$d/$m/${local.year} · $hh:$mm';
  }

  Future<void> _openSubscription() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const SubscriptionScreen()),
    );
    if (!mounted) return;
    await _refreshStatusOnly();
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    await _dispatchSend(text);
  }

  Future<void> _retryFailedSend(String localId) async {
    if (_sending) return;
    final index = _messages.indexWhere((m) => m.localId == localId);
    if (index < 0) return;
    final text = _messages[index].text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages[index] = _messages[index].copyWith(
        delivery: ChatSendDelivery.pending,
      );
      _bannerError = null;
    });
    await _dispatchSend(text, existingLocalId: localId);
  }

  Future<void> _dispatchSend(
    String text, {
    String? existingLocalId,
  }) async {
    final status = _status;
    if (status == null) return;
    if (status.isFreeLocked || status.isExhausted) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    final localId = existingLocalId ??
        'local_${DateTime.now().microsecondsSinceEpoch}';
    final now = DateTime.now();
    setState(() {
      _sending = true;
      _bannerError = null;
      _composer.clear();
      _showTyping = true;
      _showSlowHint = false;
      if (existingLocalId == null) {
        _messages.add(
          ChatHistoryMessage(
            messageId: 0,
            role: 'user',
            text: text,
            source: _effectiveSource.apiValue,
            createdAt: now,
            delivery: ChatSendDelivery.pending,
            localId: localId,
          ),
        );
      }
    });
    _scrollToEnd();
    _beginTypingWait();

    try {
      final ctx = _activeContext;
      final resultJson = await _api.sendChatMessage(
        token: token,
        message: text,
        source: _effectiveSource.apiValue,
        contextId: ctx.id ?? widget.contextId,
        context: ctx.toApiContext(),
        clientContext: ctx.toClientContextPayload(),
        languageCode: context.l10n.locale.languageCode,
      );
      if (!mounted) return;
      final result = ChatSendResult.fromJson(resultJson);
      final isCrisis = ChatTypingPolicy.isCrisisKind(result.kind);
      final dual = result.messages.length >= 2 &&
          result.messages[0].trim().isNotEmpty &&
          result.messages[1].trim().isNotEmpty;
      // PROMPT 55C: show m1 as soon as the response arrives (skip the old
      // full-reply minVisible hold when we have dual messages). Crisis and
      // single-bubble replies still use the prompt-44 hold.
      if (!dual) {
        await _awaitMinVisibleIfNeeded(isCrisis: isCrisis);
      } else {
        _cancelTypingTimers();
      }
      if (!mounted) return;
      final idx = _messages.indexWhere((m) => m.localId == localId);
      if (dual) {
        final m1 = result.messages[0].trim();
        final m2 = result.messages[1].trim();
        setState(() {
          _showSlowHint = false;
          if (idx >= 0) {
            _messages[idx] = _messages[idx].copyWith(
              messageId: result.messageId ?? 0,
              delivery: ChatSendDelivery.sent,
            );
          }
          _messages.add(
            ChatHistoryMessage(
              messageId: result.messageId ?? 0,
              role: 'assistant',
              text: m1,
              source: _effectiveSource.apiValue,
              createdAt: DateTime.now(),
            ),
          );
          // Keep Send disabled + show typing until m2.
          _sending = true;
          _showTyping = true;
          _pendingM2 = m2;
          _pendingM2MessageId = result.messageId;
          _status = status.copyWith(
            allowed: result.remaining > 0,
            dailyLimit: result.dailyLimit,
            used: result.dailyLimit - result.remaining,
            remaining: result.remaining,
          );
        });
        _scrollToEnd();
        _betweenMessagesTimer?.cancel();
        _betweenMessagesTimer = Timer(ChatTypingPolicy.betweenMessages, () {
          if (!mounted) return;
          _flushPendingM2();
        });
      } else {
        _cancelTypingTimers();
        setState(() {
          _showTyping = false;
          _showSlowHint = false;
          _sending = false;
          if (idx >= 0) {
            _messages[idx] = _messages[idx].copyWith(
              messageId: result.messageId ?? 0,
              delivery: ChatSendDelivery.sent,
            );
          }
          _messages.add(
            ChatHistoryMessage(
              messageId: result.messageId ?? 0,
              role: 'assistant',
              text: result.reply,
              source: _effectiveSource.apiValue,
              createdAt: DateTime.now(),
            ),
          );
          _status = status.copyWith(
            allowed: result.remaining > 0,
            dailyLimit: result.dailyLimit,
            used: result.dailyLimit - result.remaining,
            remaining: result.remaining,
          );
        });
        _scrollToEnd();
      }
      await _refreshStatusOnly();
    } on ApiException catch (e) {
      if (!mounted) return;
      _markSendFailed(localId: localId, error: e);
    } catch (_) {
      if (!mounted) return;
      _markSendFailed(localId: localId, error: null);
    }
  }

  void _markSendFailed({
    required String localId,
    ApiException? error,
  }) {
    _cancelTypingTimers();
    _pendingM2 = null;
    _pendingM2MessageId = null;
    setState(() {
      _sending = false;
      _showTyping = false;
      _showSlowHint = false;
      final idx = _messages.indexWhere((m) => m.localId == localId);
      if (idx >= 0) {
        _messages[idx] = _messages[idx].copyWith(
          delivery: ChatSendDelivery.failed,
        );
      }
      if (error == null) {
        _bannerError = context.l10n.chatSendError;
        return;
      }
      if (error.isRateLimited) {
        _bannerError = context.l10n.chatWaitASecond;
      } else if (error.isFeatureTierLocked) {
        _bannerError = null;
        _errorForceLocked = true;
        _errorForceExhausted = false;
      } else if (error.isFeatureLimitReached) {
        _bannerError = null;
        _errorForceLocked = false;
        _errorForceExhausted = true;
      } else if (error.isServerError) {
        _bannerError = context.l10n.errorServerInternal;
      } else {
        _bannerError = error.message.isNotEmpty
            ? error.message
            : context.l10n.chatSendError;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = _status;
    final tier = context.watch<ProfileProvider>().subscriptionTier;

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        backgroundColor: SeraColors.offWhite,
        elevation: 0,
        leading: IconButton(
          tooltip: l10n.chatBackTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            Icons.arrow_back,
            semanticLabel: l10n.chatBackTooltip,
          ),
        ),
        title: Text(
          l10n.chatTitle,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: SeraColors.blushPinkDeep,
                ),
              )
            : Column(
                children: [
                  if (status != null && status.dailyLimit > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l10n.chatRemainingToday(
                            status.remaining,
                            status.dailyLimit,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: SeraColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${l10n.chatRetentionNote} ${l10n.chatMedicalDisclaimer}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.35,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  if (_bannerError != null) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        _bannerError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SeraColors.warningRedText,
                        ),
                      ),
                    ),
                  ],
                  Expanded(child: _buildBody(l10n, theme, status, tier)),
                ],
              ),
      ),
    );
  }

  Widget _buildBody(
    AppLocalizations l10n,
    ThemeData theme,
    ChatStatus? status,
    SubscriptionTier profileTier,
  ) {
    if (status == null) {
      return Center(
        child: TextButton(
          onPressed: _bootstrap,
          child: Text(l10n.chatStatusError),
        ),
      );
    }

    final showLocked = status.isFreeLocked || _errorForceLocked;
    final showExhausted =
        !showLocked && (status.isExhausted || _errorForceExhausted);

    if (showLocked) {
      final pane = _LockedPane(
        title: l10n.chatFreeLockedTitle,
        body: l10n.chatFreeLockedBody,
        cta: l10n.chatFreeLockedCta,
        onCta: _openSubscription,
      );
      // Error-path lock: keep prior bubbles + composer (PROMPT 46B).
      if (_errorForceLocked) {
        return Column(
          children: [
            Expanded(child: _messageList(l10n)),
            Flexible(child: SingleChildScrollView(child: pane)),
            _ComposerBar(
              controller: _composer,
              sending: false,
              hint: l10n.chatComposerHint,
              sendTooltip: l10n.chatSendTooltip,
              onSend: () {},
            ),
          ],
        );
      }
      return pane;
    }

    if (showExhausted) {
      final localReset = _formatLocalReset(status.resetsAt);
      final isVip = status.tier.toLowerCase() == 'vip' ||
          profileTier == SubscriptionTier.vip;
      final pane = isVip
          ? _LockedPane(
              title: l10n.chatVipExhaustedTitle,
              body:
                  '${l10n.chatVipExhaustedBody}\n${l10n.chatResetsAtLocal(localReset)}',
              cta: null,
              onCta: null,
            )
          : _LockedPane(
              title: l10n.chatStandardExhaustedTitle,
              body:
                  '${l10n.chatStandardExhaustedBody}\n${l10n.chatResetsAtLocal(localReset)}',
              cta: l10n.chatStandardExhaustedCta,
              onCta: _openSubscription,
            );
      if (_errorForceExhausted) {
        return Column(
          children: [
            Expanded(child: _messageList(l10n)),
            Flexible(child: SingleChildScrollView(child: pane)),
            _ComposerBar(
              controller: _composer,
              sending: false,
              hint: l10n.chatComposerHint,
              sendTooltip: l10n.chatSendTooltip,
              onSend: () {},
            ),
          ],
        );
      }
      return pane;
    }

    return Column(
      children: [
        if (_activeContext.isGrounded)
          _ContextChipBar(
            label: l10n.chatTalkingAbout(_chipLabel(l10n)),
            openTooltip: l10n.chatContextOpenSourceTooltip,
            closeTooltip: l10n.chatContextChipCloseTooltip,
            onOpen: widget.onOpenContextSource == null
                ? null
                : _openContextSource,
            onClear: _clearContext,
          ),
        Expanded(child: _messageList(l10n)),
        if (!_sending)
          _SuggestedChips(
            questions: _suggestionTexts.isNotEmpty
                ? _suggestionTexts
                : l10n.chatSuggestedQuestions(_effectiveSource.apiValue),
            onTap: _fillComposer,
          ),
        _ComposerBar(
          controller: _composer,
          sending: _sending,
          hint: l10n.chatComposerHint,
          sendTooltip: l10n.chatSendTooltip,
          onSend: _send,
        ),
      ],
    );
  }

  Widget _messageList(AppLocalizations l10n) {
    final showGreeting =
        (_greetingText ?? '').trim().isNotEmpty && _messages.isEmpty;
    final greetingSlots = showGreeting ? 1 : 0;
    final itemCount =
        greetingSlots + _messages.length + (_showTyping ? 1 : 0);
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (showGreeting && index == 0) {
          return _GreetingBubble(
            label: l10n.chatAiAssistantLabel,
            text: _greetingText!,
          );
        }
        final msgIndex = index - greetingSlots;
        if (_showTyping && msgIndex == _messages.length) {
          return CiloriaTypingIndicator(showSlowHint: _showSlowHint);
        }
        final msg = _messages[msgIndex];
        return _Bubble(
          message: msg,
          onRetry: msg.isFailedSend && msg.localId != null
              ? () => unawaited(_retryFailedSend(msg.localId!))
              : null,
        );
      },
    );
  }
}

class _ContextChipBar extends StatelessWidget {
  const _ContextChipBar({
    required this.label,
    required this.openTooltip,
    required this.closeTooltip,
    required this.onOpen,
    required this.onClear,
  });

  final String label;
  final String openTooltip;
  final String closeTooltip;
  final VoidCallback? onOpen;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: SeraColors.lightPink,
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 12,
              end: 4,
              top: 6,
              bottom: 6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.blushPinkDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onOpen != null)
                  IconButton(
                    tooltip: openTooltip,
                    onPressed: onOpen,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    color: SeraColors.blushPinkDeep,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                  ),
                IconButton(
                  tooltip: closeTooltip,
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: SeraColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GreetingBubble extends StatelessWidget {
  const _GreetingBubble({
    required this.label,
    required this.text,
  });

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: SeraColors.aiBubble,
            borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: SeraColors.blushPinkDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LockedPane extends StatelessWidget {
  const _LockedPane({
    required this.title,
    required this.body,
    required this.cta,
    required this.onCta,
  });

  final String title;
  final String body;
  final String? cta;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 64,
            color: SeraColors.blushPinkDeep,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: SeraColors.blushPinkDeep,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (cta != null && onCta != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onCta,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: SeraColors.blushPinkDeep,
              ),
              child: Text(cta!),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onRetry});

  final ChatHistoryMessage message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isUser = message.isUser;
    final align =
        isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart;
    final bg = isUser ? SeraColors.userBubble : SeraColors.aiBubble;
    return Align(
      alignment: align,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(SeraColors.radiusSm),
            border: message.isFailedSend
                ? Border.all(
                    color: SeraColors.warningRed.withValues(alpha: 0.55),
                  )
                : null,
          ),
          child: Column(
            crossAxisAlignment: isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
              if (message.isFailedSend) ...[
                const SizedBox(height: 6),
                // Wrap — Row overflowed on narrow RTL bubbles (PROMPT 46B).
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      l10n.chatNotSentLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: SeraColors.warningRedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (onRetry != null)
                      TextButton(
                        onPressed: onRetry,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: SeraColors.blushPinkDeep,
                          minimumSize: const Size(40, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(l10n.chatRetrySend),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestedChips extends StatelessWidget {
  const _SuggestedChips({
    required this.questions,
    required this.onTap,
  });

  final List<String> questions;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: questions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final q = questions[index];
          return ActionChip(
            label: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis),
            onPressed: () => onTap(q),
            backgroundColor: SeraColors.lightPink,
            side: BorderSide(
              color: SeraColors.blushPink.withValues(alpha: 0.4),
            ),
          );
        },
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.sending,
    required this.hint,
    required this.sendTooltip,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final String hint;
  final String sendTooltip;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: SeraColors.surfaceWhite,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                  borderSide: BorderSide(
                    color: SeraColors.blushPink.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: sendTooltip,
              // No spinner/loading on send (PROMPT 44). Disabled while sending
              // or waiting for m2 (PROMPT 55C).
              onPressed: sending ? null : onSend,
              style: IconButton.styleFrom(
                backgroundColor: sending
                    ? SeraColors.blushPinkDeep.withValues(alpha: 0.85)
                    : SeraColors.blushPinkDeep,
                foregroundColor: Colors.white,
              ),
              icon: Icon(Icons.send_rounded, semanticLabel: sendTooltip),
            ),
          ),
        ],
      ),
    );
  }
}
