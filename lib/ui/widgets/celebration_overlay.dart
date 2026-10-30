import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Visual-only celebration burst. Always wrapped in [IgnorePointer].
///
/// Comfort answers use [CelebrationStyle.burst] (lightweight painter).
/// Subscription promo success uses [CelebrationStyle.confetti] (existing look).
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({
    super.key,
    this.duration = defaultDuration,
    this.intensity = 1.0,
    this.colors = defaultColors,
    this.style = CelebrationStyle.burst,
    this.onCompleted,
    this.playHaptic = false,
  }) : assert(intensity >= 0 && intensity <= 1.0);

  /// Same look as the plan-subscription promo success confetti (3s).
  factory CelebrationOverlay.subscription({
    Key? key,
    VoidCallback? onCompleted,
  }) {
    return CelebrationOverlay(
      key: key,
      duration: const Duration(seconds: 3),
      intensity: 1.0,
      colors: defaultColors,
      style: CelebrationStyle.confetti,
      onCompleted: onCompleted,
      playHaptic: false,
    );
  }

  static const Duration defaultDuration = Duration(milliseconds: 1500);
  static const Duration maxComfortDuration = Duration(seconds: 2);
  static const Duration reduceMotionDuration = Duration(milliseconds: 600);

  static const List<Color> defaultColors = [
    SeraColors.primaryPink,
    SeraColors.sageGreen,
    SeraColors.vipGold,
    SeraColors.lightPink,
    SeraColors.darkSage,
  ];

  final Duration duration;
  final double intensity;
  final List<Color> colors;
  final CelebrationStyle style;
  final VoidCallback? onCompleted;
  final bool playHaptic;

  static Duration clampDuration(Duration d) {
    if (d > maxComfortDuration) return maxComfortDuration;
    if (d < Duration.zero) return Duration.zero;
    return d;
  }

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

enum CelebrationStyle { burst, confetti }

/// Inserts a root [CelebrationOverlay] that self-removes when finished.
OverlayEntry insertCelebrationOverlay(
  BuildContext context, {
  Duration duration = CelebrationOverlay.defaultDuration,
  double intensity = 0.85,
  List<Color> colors = CelebrationOverlay.defaultColors,
  CelebrationStyle style = CelebrationStyle.burst,
  bool playHaptic = true,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return CelebrationOverlay(
        duration: CelebrationOverlay.clampDuration(duration),
        intensity: intensity,
        colors: colors,
        style: style,
        playHaptic: playHaptic,
        onCompleted: () {
          entry.remove();
        },
      );
    },
  );
  overlay.insert(entry);
  return entry;
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  ConfettiController? _confetti;
  List<_Particle>? _particles;
  bool _finished = false;
  bool _hapticPlayed = false;

  Duration get _effectiveDuration {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      return CelebrationOverlay.reduceMotionDuration;
    }
    if (widget.style == CelebrationStyle.confetti) {
      return widget.duration;
    }
    return CelebrationOverlay.clampDuration(widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null || _finished) return;

    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = _effectiveDuration;

    if (widget.style == CelebrationStyle.confetti && !reduce) {
      _confetti = ConfettiController(duration: duration)..play();
    }

    _controller = AnimationController(vsync: this, duration: duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _finish();
        }
      })
      ..forward();

    if (!reduce && widget.style == CelebrationStyle.burst) {
      _particles = _buildParticles(widget.intensity, widget.colors);
    }

    if (widget.playHaptic && !_hapticPlayed) {
      _hapticPlayed = true;
      HapticFeedback.lightImpact();
    }
  }

  List<_Particle> _buildParticles(double intensity, List<Color> colors) {
    final count = (12 + (18 * intensity)).round().clamp(8, 28);
    final rnd = math.Random(7);
    return List<_Particle>.generate(count, (i) {
      final angle = (i / count) * math.pi * 2 + rnd.nextDouble() * 0.4;
      final speed = 0.35 + rnd.nextDouble() * 0.55 * intensity;
      return _Particle(
        dx: math.cos(angle) * speed,
        dy: math.sin(angle) * speed - 0.35,
        color: colors[i % colors.length],
        size: 3.0 + rnd.nextDouble() * 3.5 * intensity,
        spin: (rnd.nextDouble() - 0.5) * 4,
      );
    });
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onCompleted?.call();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    _confetti?.dispose();
    _confetti = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return const SizedBox.shrink();
    }

    final reduce = MediaQuery.disableAnimationsOf(context);
    final controller = _controller;

    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox.expand(
          child: reduce || _particles == null && widget.style != CelebrationStyle.confetti
              ? _ReduceMotionGlow(controller: controller)
              : widget.style == CelebrationStyle.confetti && _confetti != null
                  ? KeyedSubtree(
                      key: const ValueKey('celebration_confetti'),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConfettiWidget(
                          confettiController: _confetti!,
                          blastDirectionality: BlastDirectionality.explosive,
                          shouldLoop: false,
                          colors: widget.colors,
                          numberOfParticles:
                              (28 * widget.intensity).round().clamp(8, 36),
                          maxBlastForce: 24 * widget.intensity,
                          minBlastForce: 8 * widget.intensity,
                          emissionFrequency: 0.08,
                          gravity: 0.18,
                        ),
                      ),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('celebration_particles'),
                      child: AnimatedBuilder(
                        animation: controller!,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _BurstPainter(
                              progress: controller.value,
                              particles: _particles!,
                            ),
                            size: Size.infinite,
                          );
                        },
                      ),
                    ),
        ),
      ),
    );
  }
}

class _ReduceMotionGlow extends StatelessWidget {
  const _ReduceMotionGlow({required this.controller});

  final AnimationController? controller;

  @override
  Widget build(BuildContext context) {
    final t = controller?.value ?? 1.0;
    final opacity = (1.0 - (t - 0.55).clamp(0.0, 1.0) / 0.45).clamp(0.0, 1.0);
    return KeyedSubtree(
      key: const ValueKey('celebration_reduce_motion'),
      child: Opacity(
        opacity: opacity,
        child: Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: SeraColors.vipGold.withValues(alpha: 0.18),
              boxShadow: [
                BoxShadow(
                  color: SeraColors.vipGold.withValues(alpha: 0.35),
                  blurRadius: 28,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              color: SeraColors.vipGoldDeep,
              size: 36,
            ),
          ),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.dx,
    required this.dy,
    required this.color,
    required this.size,
    required this.spin,
  });

  final double dx;
  final double dy;
  final Color color;
  final double size;
  final double spin;
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.progress, required this.particles});

  final double progress;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final paint = Paint()..style = PaintingStyle.fill;
    final fade = progress < 0.7 ? 1.0 : (1.0 - (progress - 0.7) / 0.3);

    for (final p in particles) {
      final t = Curves.easeOutCubic.transform(progress);
      final pos = center + Offset(p.dx * size.shortestSide * 0.55 * t,
          p.dy * size.shortestSide * 0.55 * t + 40 * t * t);
      paint.color = p.color.withValues(alpha: (0.9 * fade).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
