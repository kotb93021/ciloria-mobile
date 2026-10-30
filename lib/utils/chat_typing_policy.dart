/// Timing rules for the "Ciloria is typing…" indicator (PROMPT 28 part 1).
class ChatTypingPolicy {
  ChatTypingPolicy._();

  /// Minimum time the indicator stays visible for normal (non-crisis) replies.
  static const Duration minVisible = Duration(milliseconds: 800);

  /// Cap on artificial hold after the reply is already ready.
  static const Duration maxArtificialHold = Duration(seconds: 2);

  /// After this wait for the network reply, show a calm "taking longer" line.
  static const Duration slowHintAfter = Duration(seconds: 12);

  /// How long to keep showing dots after the reply payload is ready.
  ///
  /// Crisis / distress template replies (`isCrisis: true`) get zero hold.
  /// Artificial hold never exceeds [maxArtificialHold].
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
    final needed = minVisible - elapsedUntilReply;
    if (needed > maxArtificialHold) {
      return maxArtificialHold;
    }
    return needed;
  }

  static bool isCrisisKind(String? kind) {
    final k = (kind ?? '').trim().toLowerCase();
    return k == 'distress_support' || k == 'crisis' || k == 'distress';
  }
}
