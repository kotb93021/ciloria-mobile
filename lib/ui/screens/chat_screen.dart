import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/chat_typing_policy.dart';
import '../theme.dart';
import '../widgets/ciloria_typing_indicator.dart';
import 'subscription_screen.dart';

/// Ciloria AI chat v2 — quota-aware composer with soft Free / exhausted gates.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.source = ChatSource.home,
    this.contextId,
    this.apiService,
    this.initialStatus,
    this.initialMessages,
    this.initialComposerText,
  });

  final ChatSource source;
  final int? contextId;
  final ApiService? apiService;

  /// Test / preview overrides (skip network when set).
  final ChatStatus? initialStatus;
  final List<ChatHistoryMessage>? initialMessages;

  /// Prefills the composer (editable). Never auto-sends.
  final String? initialComposerText;

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

@visibleForTesting
class ChatScreenState extends State<ChatScreen> {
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
  Completer<void>? _minVisibleCompleter;
  /// Optimistic user bubble text — restored to composer on failure.
  String? _pendingUserText;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? ApiService();
    final draft = (widget.initialComposerText ?? '').trim();
    if (draft.isNotEmpty) {
      _composer.text = draft;
      _composer.selection = TextSelection.collapsed(offset: draft.length);
    }
    if (widget.initialStatus != null) {
      _status = widget.initialStatus;
      _messages.addAll(widget.initialMessages ?? const []);
      _loading = false;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    }
  }

  @override
  void dispose() {
    _cancelTypingTimers();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _cancelTypingTimers() {
    _slowHintTimer?.cancel();
    _slowHintTimer = null;
    _minVisibleTimer?.cancel();
    _minVisibleTimer = null;
    final min = _minVisibleCompleter;
    _minVisibleCompleter = null;
    if (min != null && !min.isCompleted) {
      min.complete();
    }
  }

  void _beginTypingWait() {
    _cancelTypingTimers();
    final minHold = ChatTypingPolicy.minVisible > ChatTypingPolicy.maxArtificialHold
        ? ChatTypingPolicy.maxArtificialHold
        : ChatTypingPolicy.minVisible;
    final minCompleter = Completer<void>();
    _minVisibleCompleter = minCompleter;
    _minVisibleTimer = Timer(minHold, () {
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
      final statusJson = await _api.fetchChatStatus(
        token: token,
        languageCode: languageCode,
      );
      final histJson = await _api.fetchChatHistory(
        token: token,
        languageCode: languageCode,
      );
      if (!mounted) return;
      setState(() {
        _status = ChatStatus.fromJson(statusJson);
        _messages
          ..clear()
          ..addAll(histJson.map(ChatHistoryMessage.fromJson));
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
    final status = _status;
    if (status == null) return;
    if (status.isFreeLocked || status.isExhausted) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    final now = DateTime.now();
    setState(() {
      _sending = true;
      _bannerError = null;
      _pendingUserText = text;
      _composer.clear();
      _showTyping = true;
      _showSlowHint = false;
      _messages.add(
        ChatHistoryMessage(
          messageId: 0,
          role: 'user',
          text: text,
          source: widget.source.apiValue,
          createdAt: now,
        ),
      );
    });
    _scrollToEnd();
    _beginTypingWait();

    try {
      final resultJson = await _api.sendChatMessage(
        token: token,
        message: text,
        source: widget.source.apiValue,
        contextId: widget.contextId,
        languageCode: context.l10n.locale.languageCode,
      );
      if (!mounted) return;
      final result = ChatSendResult.fromJson(resultJson);
      await _awaitMinVisibleIfNeeded(
        isCrisis: ChatTypingPolicy.isCrisisKind(result.kind),
      );
      if (!mounted) return;
      _cancelTypingTimers();
      setState(() {
        _showTyping = false;
        _showSlowHint = false;
        _sending = false;
        _pendingUserText = null;
        _messages.add(
          ChatHistoryMessage(
            messageId: result.messageId ?? 0,
            role: 'assistant',
            text: result.reply,
            source: widget.source.apiValue,
            createdAt: DateTime.now(),
          ),
        );
        _status = ChatStatus(
          allowed: result.remaining > 0,
          tier: status.tier,
          dailyLimit: result.dailyLimit,
          used: result.dailyLimit - result.remaining,
          remaining: result.remaining,
          resetsAt: status.resetsAt,
          requiredTier: status.requiredTier,
          dayBoundary: status.dayBoundary,
        );
      });
      _scrollToEnd();
      await _refreshStatusOnly();
    } on ApiException catch (e) {
      if (!mounted) return;
      _cancelTypingTimers();
      // Restore typed text and drop optimistic user bubble on failure.
      setState(() {
        _sending = false;
        _showTyping = false;
        _showSlowHint = false;
        if (_messages.isNotEmpty && _messages.last.isUser) {
          _messages.removeLast();
        }
        final pending = _pendingUserText;
        _pendingUserText = null;
        if (pending != null && pending.isNotEmpty) {
          _composer.text = pending;
          _composer.selection =
              TextSelection.collapsed(offset: pending.length);
        }
        if (e.isRateLimited) {
          _bannerError = context.l10n.chatWaitASecond;
        } else if (e.isFeatureTierLocked) {
          _bannerError = null;
          _errorForceLocked = true;
          _errorForceExhausted = false;
        } else if (e.isFeatureLimitReached) {
          _bannerError = null;
          _errorForceLocked = false;
          _errorForceExhausted = true;
        } else if (e.isServerError) {
          _bannerError = context.l10n.errorServerInternal;
        } else {
          _bannerError = e.message.isNotEmpty
              ? e.message
              : context.l10n.chatSendError;
        }
      });
    } catch (_) {
      if (!mounted) return;
      _cancelTypingTimers();
      setState(() {
        _sending = false;
        _showTyping = false;
        _showSlowHint = false;
        if (_messages.isNotEmpty && _messages.last.isUser) {
          _messages.removeLast();
        }
        final pending = _pendingUserText;
        _pendingUserText = null;
        if (pending != null && pending.isNotEmpty) {
          _composer.text = pending;
          _composer.selection =
              TextSelection.collapsed(offset: pending.length);
        }
        _bannerError = context.l10n.chatSendError;
      });
    }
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
      // Error-path lock: keep composer so typed text stays visible.
      if (_errorForceLocked) {
        return Column(
          children: [
            Expanded(child: pane),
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
            Expanded(child: pane),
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

    final itemCount = _messages.length + (_showTyping ? 1 : 0);
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            itemCount: itemCount,
            itemBuilder: (context, index) {
              if (_showTyping && index == _messages.length) {
                return CiloriaTypingIndicator(showSlowHint: _showSlowHint);
              }
              final msg = _messages[index];
              return _Bubble(message: msg);
            },
          ),
        ),
        if (!_sending)
          _SuggestedChips(
            questions: l10n.chatSuggestedQuestions(widget.source.apiValue),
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
  const _Bubble({required this.message});

  final ChatHistoryMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          ),
          child: Text(
            message.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textBody,
              fontSize: 13.5,
              height: 1.35,
            ),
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
              onPressed: sending ? null : onSend,
              style: IconButton.styleFrom(
                backgroundColor: SeraColors.blushPinkDeep,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    SeraColors.blushPinkDeep.withValues(alpha: 0.4),
              ),
              icon: sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(Icons.send_rounded, semanticLabel: sendTooltip),
            ),
          ),
        ],
      ),
    );
  }
}
