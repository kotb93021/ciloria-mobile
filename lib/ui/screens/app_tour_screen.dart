import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';
import 'auth_gate.dart';

/// First-launch product tour (separate from skin-profile onboarding).
///
/// Only the three core features are introduced here as pages. Full feature
/// and plan details appear later as home coach-mark tips after the skin
/// questionnaire.
class AppTourScreen extends StatefulWidget {
  const AppTourScreen({super.key, this.onFinished});

  /// Optional hook after the tour is dismissed. Navigation to [AuthGate]
  /// is handled by this screen so callers do not need a live [BuildContext].
  final VoidCallback? onFinished;

  /// Bumped when the tour is slimmed to the three core feature pages.
  static const prefsKey = 'is_first_time_user_v3';

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefsKey) ?? true;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefsKey, false);
  }

  @override
  State<AppTourScreen> createState() => _AppTourScreenState();
}

class _AppTourScreenState extends State<AppTourScreen> {
  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  static List<_TourPageData> _pages(AppLocalizations l10n) => [
    _TourPageData(
      emoji: '📸',
      title: l10n.tourScanTitle,
      body: l10n.tourScanBody,
      accent: SeraColors.sageGreenDeep,
    ),
    _TourPageData(
      emoji: '🪞',
      title: l10n.tourFaceTitle,
      body: l10n.tourFaceBody,
      accent: SeraColors.blushPinkDeep,
    ),
    _TourPageData(
      emoji: '🧴',
      title: l10n.tourShelfTitle,
      body: l10n.tourShelfBody,
      accent: SeraColors.sageGreenDeep,
    ),
  ];

  Future<void> _finish() async {
    if (_finishing) {
      return;
    }
    _finishing = true;

    await AppTourScreen.markSeen();
    if (!mounted) {
      return;
    }

    widget.onFinished?.call();
    if (!mounted) {
      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = _pages(l10n);
    final isLast = _index >= pages.length - 1;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              SeraColors.lightPink,
              SeraColors.cream,
              SeraColors.sageGreenLight,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _finish,
                  child: Text(
                    l10n.tourSkip,
                    style: const TextStyle(
                      color: SeraColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: page.accent.withValues(alpha: 0.12),
                              border: Border.all(
                                color: page.accent.withValues(alpha: 0.35),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              page.emoji,
                              style: const TextStyle(fontSize: 56),
                            ),
                          ),
                          const SizedBox(height: 36),
                          Text(
                            page.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: page.accent,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            page.body,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: SeraColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pages.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? SeraColors.blushPinkDeep
                          : SeraColors.blushPink.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: FilledButton(
                  onPressed: () async {
                    if (isLast) {
                      await _finish();
                      return;
                    }
                    await _controller.nextPage(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: SeraColors.blushPinkDeep,
                  ),
                  child: Text(isLast ? l10n.tourGetStarted : l10n.tourNext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TourPageData {
  const _TourPageData({
    required this.emoji,
    required this.title,
    required this.body,
    required this.accent,
  });

  final String emoji;
  final String title;
  final String body;
  final Color accent;
}
