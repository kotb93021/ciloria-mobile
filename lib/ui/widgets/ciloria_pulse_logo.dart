import 'package:flutter/material.dart';

/// Soft pulsing sunflower mark — transparent-bg pulse asset for loading states.
class CiloriaPulseLogo extends StatefulWidget {
  const CiloriaPulseLogo({
    super.key,
    this.size = 120,
  });

  static const assetPath = 'assets/pulse/logo.png';

  final double size;

  @override
  State<CiloriaPulseLogo> createState() => _CiloriaPulseLogoState();
}

class _CiloriaPulseLogoState extends State<CiloriaPulseLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _fade = Tween<double>(begin: 0.72, end: 1).animate(curve);
    _scale = Tween<double>(begin: 0.88, end: 1.04).animate(curve);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: Image.asset(
          CiloriaPulseLogo.assetPath,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
