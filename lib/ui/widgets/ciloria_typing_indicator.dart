import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Incoming-side "Ciloria is composing…" bubble with three dots.
class CiloriaTypingIndicator extends StatefulWidget {
  const CiloriaTypingIndicator({
    super.key,
    this.showSlowHint = false,
  });

  final bool showSlowHint;

  @override
  State<CiloriaTypingIndicator> createState() => _CiloriaTypingIndicatorState();
}

class _CiloriaTypingIndicatorState extends State<CiloriaTypingIndicator>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller?.dispose();
      _controller = null;
      return;
    }
    _controller ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final controller = _controller;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        liveRegion: true,
        label: widget.showSlowHint
            ? l10n.chatTypingSlowHint
            : l10n.chatTypingIndicatorLabel,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: SeraColors.aiBubble,
              borderRadius: BorderRadius.circular(SeraColors.radiusSm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (reduce || controller == null)
                  const _StaticDots()
                else
                  AnimatedBuilder(
                    animation: controller,
                    builder: (context, _) {
                      return _AnimatedDots(progress: controller.value);
                    },
                  ),
                if (widget.showSlowHint) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.chatTypingSlowHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                      height: 1.3,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StaticDots extends StatelessWidget {
  const _StaticDots();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(opacity: 0.85),
        SizedBox(width: 5),
        _Dot(opacity: 0.55),
        SizedBox(width: 5),
        _Dot(opacity: 0.35),
      ],
    );
  }
}

class _AnimatedDots extends StatelessWidget {
  const _AnimatedDots({required this.progress});

  final double progress;

  double _opacityFor(int index) {
    // Stagger three pulses across the loop.
    final phase = (progress + index / 3) % 1.0;
    if (phase < 0.5) {
      return 0.35 + 0.65 * (phase * 2);
    }
    return 1.0 - 0.65 * ((phase - 0.5) * 2);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          _Dot(opacity: _opacityFor(i)),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.opacity});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity.clamp(0.25, 1.0),
      child: Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: SeraColors.sageGreenDeep,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
