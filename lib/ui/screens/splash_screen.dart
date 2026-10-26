import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/language_provider.dart';
import '../theme.dart';
import 'app_tour_screen.dart';
import 'auth_gate.dart';
import 'language_picker_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const _logoAsset = 'assets/images/logo.png';
  static const _introDuration = Duration(milliseconds: 1800);
  static const _navigateAfter = Duration(seconds: 5);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: SplashScreen._introDuration,
    );

    final curve = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutCubic,
    );

    _fade = Tween<double>(begin: 0, end: 1).animate(curve);
    _scale = Tween<double>(begin: 0.85, end: 1).animate(curve);

    _introController.forward();

    Future<void>.delayed(SplashScreen._navigateAfter, _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted) {
      return;
    }

    final language = context.read<LanguageProvider>();
    if (!language.languageChosen) {
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const LanguagePickerScreen(),
        ),
      );
      return;
    }

    final showTour = await AppTourScreen.shouldShow();
    if (!mounted) {
      return;
    }

    if (showTour) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const AppTourScreen(),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const AuthGate(),
      ),
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoWidth = MediaQuery.sizeOf(context).width * 0.72;

    return Scaffold(
      backgroundColor: SeraColors.splashBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: SeraColors.splashBackground,
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Image.asset(
                SplashScreen._logoAsset,
                width: logoWidth.clamp(240, 380),
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
