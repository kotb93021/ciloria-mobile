import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// 48×48 hit target with gold check when selected (brand [SeraColors.ciloriaGold]).
class GoldenRoutineCheck extends StatefulWidget {
  const GoldenRoutineCheck({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final bool enabled;

  @override
  State<GoldenRoutineCheck> createState() => _GoldenRoutineCheckState();
}

class _GoldenRoutineCheckState extends State<GoldenRoutineCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _draw;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _draw = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    if (widget.value) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant GoldenRoutineCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) {
      return;
    }
    final disableAnim = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.value) {
      if (disableAnim) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
        if (widget.enabled) {
          HapticFeedback.lightImpact();
        }
      }
    } else {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.enabled || widget.onChanged == null) {
      return;
    }
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final gold = SeraColors.ciloriaGold;
    final border = widget.value
        ? gold
        : SeraColors.blushPinkDeep.withValues(alpha: 0.7);

    return Semantics(
      label: widget.semanticLabel,
      checked: widget.value,
      enabled: widget.enabled,
      button: true,
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          onPressed: widget.enabled ? _handleTap : null,
          icon: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = widget.value ? _scale.value.clamp(0.0, 1.2) : 0.0;
              final scale = widget.value ? (0.8 + 0.2 * t.clamp(0.0, 1.0)) : 1.0;
              return Transform.scale(
                scale: scale,
                child: CustomPaint(
                  size: const Size(26, 26),
                  painter: _GoldCheckPainter(
                    checked: widget.value,
                    borderColor: border,
                    fillColor: gold,
                    checkColor: Colors.white,
                    drawProgress: widget.value ? _draw.value : 0,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GoldCheckPainter extends CustomPainter {
  _GoldCheckPainter({
    required this.checked,
    required this.borderColor,
    required this.fillColor,
    required this.checkColor,
    required this.drawProgress,
  });

  final bool checked;
  final Color borderColor;
  final Color fillColor;
  final Color checkColor;
  final double drawProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = borderColor;
    if (checked) {
      canvas.drawRRect(rect, Paint()..color = fillColor);
    }
    canvas.drawRRect(rect, borderPaint);

    if (!checked || drawProgress <= 0) {
      return;
    }

    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.52)
      ..lineTo(size.width * 0.42, size.height * 0.70)
      ..lineTo(size.width * 0.78, size.height * 0.30);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) {
      return;
    }
    final metric = metrics.first;
    final extract = metric.extractPath(0, metric.length * drawProgress);
    final checkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = checkColor;
    canvas.drawPath(extract, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _GoldCheckPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.drawProgress != drawProgress ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.fillColor != fillColor;
  }
}
