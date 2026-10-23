import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';

/// Shown right after a successful new registration.
class EmailVerificationPendingScreen extends StatefulWidget {
  const EmailVerificationPendingScreen({super.key});

  @override
  State<EmailVerificationPendingScreen> createState() =>
      _EmailVerificationPendingScreenState();
}

class _EmailVerificationPendingScreenState
    extends State<EmailVerificationPendingScreen> {
  static const _cooldown = Duration(minutes: 2);

  Timer? _ticker;
  DateTime? _cooldownUntil;
  bool _sending = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _secondsLeft {
    final until = _cooldownUntil;
    if (until == null) {
      return 0;
    }
    final left = until.difference(DateTime.now()).inSeconds;
    return left > 0 ? left : 0;
  }

  bool get _canResend => _secondsLeft == 0 && !_sending;

  void _startCooldown() {
    _cooldownUntil = DateTime.now().add(_cooldown);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      if (_secondsLeft <= 0) {
        _ticker?.cancel();
      }
      setState(() {});
    });
    setState(() {});
  }

  Future<void> _resend() async {
    final email = context.read<AuthProvider>().email;
    if (email == null || email.isEmpty || !_canResend) {
      return;
    }
    setState(() => _sending = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final message = await context.read<AuthProvider>().resendVerification(
          email: email,
          languageCode: languageCode,
        );
    if (!mounted) {
      return;
    }
    setState(() => _sending = false);
    if (message != null) {
      SeraSnackBar.showSuccess(context, message);
      _startCooldown();
    } else {
      final err = context.read<AuthProvider>().errorMessage;
      if (err != null) {
        SeraSnackBar.showError(context, err);
      }
    }
  }

  void _continueToApp() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final email = context.watch<AuthProvider>().email ?? '';
    final left = _secondsLeft;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                '📩',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              Text(
                l10n.verifyEmailTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: SeraColors.darkSage,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              Text(
                l10n.verifyEmailBody(email),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: SeraColors.spacingXl),
              FilledButton(
                onPressed: _canResend ? _resend : null,
                child: _sending
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(
                            left > 0
                            ? l10n.resendVerificationCooldown(left)
                            : l10n.resendVerificationButton,
                      ),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              TextButton(
                onPressed: _continueToApp,
                child: Text(l10n.verifyEmailContinue),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
