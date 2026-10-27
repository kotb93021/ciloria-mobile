import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/app_languages.dart';
import '../theme.dart';
import '../widgets/language_list.dart';
import 'app_tour_screen.dart';
import 'auth_gate.dart';

/// First-launch language choice — shown once before tour / auth.
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({super.key});

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  AppLanguage? _selected;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selected ??= () {
      final language = context.read<LanguageProvider>();
      return language.currentLanguage.isAvailable
          ? language.currentLanguage
          : preselectAppLanguage(
              language.locale.languageCode,
              deviceCountryCode: language.countryCode,
            );
    }();
  }

  Future<void> _continue() async {
    final selected = _selected;
    if (_busy || selected == null || !selected.isAvailable) {
      return;
    }
    setState(() => _busy = true);
    final language = context.read<LanguageProvider>();
    await language.completeLanguageChoice(selected);
    if (!mounted) {
      return;
    }

    final showTour = await AppTourScreen.shouldShow();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            showTour ? const AppTourScreen() : const AuthGate(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // Live Directionality follows selection instantly via LanguageProvider.
    context.watch<LanguageProvider>();
    final selected = _selected ?? fallbackAppLanguage;

    return Scaffold(
      backgroundColor: SeraColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.languageChooseTitleEn,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: SeraColors.blushPinkDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.languageChooseTitleAr,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: SeraColors.textBody,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: LanguageList(
                  selectedCode: selected.code,
                  onSelectAvailable: (lang) async {
                    setState(() => _selected = lang);
                    await context.read<LanguageProvider>().setAppLanguage(lang);
                  },
                  onTapUnavailable: (_) =>
                      showLanguageComingSoonMessage(context),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _continue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: SeraColors.ciloriaGold,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  selected.continueLabel ?? 'Continue',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
