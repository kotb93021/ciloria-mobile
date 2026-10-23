import 'package:flutter/material.dart';

import '../theme.dart';

/// Very faint scattered petals/leaves for Home atmosphere (5–8% opacity).
class HomeBotanicalBackdrop extends StatelessWidget {
  const HomeBotanicalBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: CustomPaint(
        painter: _PetalTexturePainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _PetalTexturePainter extends CustomPainter {
  const _PetalTexturePainter();

  static const _seeds = <(double, double, double, double, bool)>[
    // xFrac, yFrac, size, rotationRad, isLeaf
    (0.08, 0.12, 18, 0.4, false),
    (0.86, 0.08, 16, -0.6, true),
    (0.72, 0.22, 14, 1.1, false),
    (0.14, 0.34, 15, -1.2, true),
    (0.92, 0.40, 17, 0.2, false),
    (0.05, 0.55, 13, 0.9, false),
    (0.78, 0.58, 16, -0.35, true),
    (0.22, 0.70, 14, 1.4, false),
    (0.88, 0.76, 15, -0.8, true),
    (0.10, 0.88, 17, 0.15, false),
    (0.55, 0.92, 13, -1.0, true),
    (0.40, 0.18, 12, 0.7, true),
    (0.60, 0.45, 11, -0.5, false),
    (0.35, 0.82, 12, 0.3, false),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pink = Paint()
      ..color = SeraColors.primaryPink.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    final sage = Paint()
      ..color = SeraColors.sageGreen.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    for (final (xf, yf, s, rot, isLeaf) in _seeds) {
      final center = Offset(size.width * xf, size.height * yf);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rot);
      if (isLeaf) {
        _drawLeaf(canvas, sage, s);
      } else {
        _drawPetal(canvas, pink, s);
      }
      canvas.restore();
    }
  }

  void _drawPetal(Canvas canvas, Paint paint, double size) {
    final path = Path()
      ..moveTo(0, -size)
      ..cubicTo(size * 0.55, -size * 0.55, size * 0.55, size * 0.2, 0, size * 0.55)
      ..cubicTo(-size * 0.55, size * 0.2, -size * 0.55, -size * 0.55, 0, -size)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawLeaf(Canvas canvas, Paint paint, double size) {
    final path = Path()
      ..moveTo(0, -size * 0.9)
      ..cubicTo(size * 0.7, -size * 0.3, size * 0.55, size * 0.5, 0, size * 0.85)
      ..cubicTo(-size * 0.55, size * 0.5, -size * 0.7, -size * 0.3, 0, -size * 0.9)
      ..close();
    canvas.drawPath(path, paint);
    // faint midrib
    final rib = Paint()
      ..color = SeraColors.sageGreen.withValues(alpha: 0.04)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, -size * 0.7), Offset(0, size * 0.6), rib);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tiny brand mark that breathes slowly (1.0 → 1.02 over ~3s).
class SoftPulseMark extends StatefulWidget {
  const SoftPulseMark({super.key, this.size = 28});

  final double size;

  @override
  State<SoftPulseMark> createState() => _SoftPulseMarkState();
}

class _SoftPulseMarkState extends State<SoftPulseMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 1, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(
        Icons.spa_rounded,
        size: widget.size,
        color: SeraColors.primaryPink.withValues(alpha: 0.85),
      ),
    );
  }
}
