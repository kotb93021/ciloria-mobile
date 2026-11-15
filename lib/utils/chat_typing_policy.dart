/// Timing rules for the "Ciloria is typing…" indicator (PROMPT 44).
class ChatTypingPolicy {
  ChatTypingPolicy._();

  /// Minimum time the indicator stays visible for normal (non-crisis) replies.
  /// Owner decision: ~3s messaging feel (replaces earlier 800ms / 2s cap).
  static const Duration minVisible = Duration(seconds: 3);

  /// PROMPT 55C — pause between m1 and m2 after the response arrives.
  /// Stub value (3s) until implementation sets 2.5s — fail-first.
  static const Duration betweenMessages = Duration(seconds: 3);

  /// Kept for older call sites; equals [minVisible] (no shorter artificial cap).
  static const Duration maxArtificialHold = Duration(seconds: 3);

  /// After this wait for the network reply, show a calm "taking longer" line.
  static const Duration slowHintAfter = Duration(seconds: 12);

  /// How long to keep showing dots after the reply payload is ready.
  ///
  /// Crisis / distress template replies (`isCrisis: true`) get zero hold.
  /// Fast replies are held until [minVisible] has elapsed from send.
  static Duration artificialHoldAfterReply({
    required Duration elapsedUntilReply,
    required bool isCrisis,
  }) {
    if (isCrisis) {
      return Duration.zero;
    }
    if (elapsedUntilReply >= minVisible) {
      return Duration.zero;
    }
    return minVisible - elapsedUntilReply;
  }

  static bool isCrisisKind(String? kind) {
    final k = (kind ?? '').trim().toLowerCase();
    return k == 'distress_support' || k == 'crisis' || k == 'distress';
  }
}
