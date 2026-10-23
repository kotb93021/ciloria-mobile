import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Soft animated Ciloria character companion for loading / empty / home cues.
class CiloriaBadge extends StatefulWidget {
  const CiloriaBadge({
    super.key,
    this.size = 48,
    this.animate = true,
    this.celebrate = false,
  });

  static const assetPath = 'assets/ciloria/character.png';

  /// Display size in logical pixels (width & height).
  final double size;

  /// When false, shows a static image (e.g. tiny decorative chips).
  final bool animate;

  /// One-shot joy pulse (~1s): scale up more than the idle breath.
  final bool celebrate;

  @override
  State<CiloriaBadge> createState() => _CiloriaBadgeState();
}

class _CiloriaBadgeState extends State<CiloriaBadge>
    with TickerProviderStateMixin {
  AnimationController? _breath;
  late final AnimationController _celebrate;
  late final Animation<double> _celebrateScale;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _breath = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 3),
      )..repeat(reverse: true);
    }
    _celebrate = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _celebrateScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.14)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.14, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 55,
      ),
    ]).animate(_celebrate);

    if (widget.celebrate) {
      _celebrate.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant CiloriaBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.celebrate && !oldWidget.celebrate) {
      _celebrate.forward(from: 0);
    }
    if (oldWidget.animate != widget.animate) {
      if (widget.animate) {
        _breath ??= AnimationController(
          vsync: this,
          duration: const Duration(seconds: 3),
        )..repeat(reverse: true);
      } else {
        _breath?.dispose();
        _breath = null;
      }
    }
  }

  @override
  void dispose() {
    _breath?.dispose();
    _celebrate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      CiloriaBadge.assetPath,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.high,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([
        ?_breath,
        _celebrate,
      ]),
      builder: (context, child) {
        var scale = 1.0;
        var angle = 0.0;
        final breath = _breath;
        if (breath != null && !widget.celebrate) {
          final t = Curves.easeInOut.transform(breath.value);
          scale = 1.0 + (0.015 * t);
          angle = (0.5 * math.pi / 180) * (t * 2 - 1);
        }
        if (widget.celebrate || _celebrate.isAnimating) {
          scale = _celebrateScale.value;
          angle = 0;
        }
        return Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: image,
      ),
    );
  }
}
