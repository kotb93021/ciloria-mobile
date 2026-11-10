import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_context.dart';
import '../../models/chat_models.dart';
import '../../models/subscription_tier.dart';
import '../../providers/profile_provider.dart';
import '../screens/chat_screen.dart';
import '../theme.dart';

/// Soft entry to chat. Free users see a lock icon; no automatic popups.
class ChatEntryButton extends StatelessWidget {
  const ChatEntryButton({
    super.key,
    required this.source,
    this.contextId,
    this.chatContext = ChatContext.none,
    this.onOpenContextSource,
    this.initialComposerText,
    this.label,
    this.iconOnly = false,
    this.compact = false,
  });

  final ChatSource source;
  final int? contextId;

  /// PROMPT 34B — grounded feature context for this entry.
  final ChatContext chatContext;
  final ChatContextSourceOpener? onOpenContextSource;
  final String? initialComposerText;

  final String? label;
  final bool iconOnly;
  final bool compact;

  Future<void> _open(BuildContext context) async {
    final ctx = chatContext.isGrounded
        ? chatContext
        : (contextId != null && contextId! > 0
            ? ChatContext(
                kind: source == ChatSource.faceScan ||
                        source == ChatSource.treatment
                    ? ChatContextKind.faceScan
                    : source == ChatSource.course
                        ? ChatContextKind.course
                        : source == ChatSource.productScan
                            ? ChatContextKind.productScan
                            : ChatContextKind.none,
                id: contextId,
              )
            : ChatContext.none);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          source: ctx.isGrounded ? ctx.chatSource : source,
          contextId: ctx.id ?? contextId,
          chatContext: ctx,
          onOpenContextSource: onOpenContextSource,
          initialComposerText: initialComposerText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isFree =
        context.watch<ProfileProvider>().subscriptionTier ==
            SubscriptionTier.free;
    final text = label ?? l10n.chatOpenTooltip;

    if (iconOnly) {
      return IconButton(
        tooltip: text,
        onPressed: () => _open(context),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              color: SeraColors.blushPinkDeep,
              semanticLabel: text,
            ),
            if (isFree)
              PositionedDirectional(
                end: -4,
                top: -4,
                child: Icon(
                  Icons.lock_rounded,
                  size: 14,
                  color: SeraColors.vipGold,
                  semanticLabel: l10n.chatFreeLockedTitle,
                ),
              ),
          ],
        ),
      );
    }

    return TextButton.icon(
      onPressed: () => _open(context),
      style: TextButton.styleFrom(
        foregroundColor: SeraColors.blushPinkDeep,
        minimumSize: Size(compact ? 48 : 64, 48),
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
      ),
      icon: Icon(
        isFree ? Icons.lock_outline_rounded : Icons.chat_bubble_outline_rounded,
        size: 20,
      ),
      label: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
