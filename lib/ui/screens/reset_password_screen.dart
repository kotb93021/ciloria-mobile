import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});

  final String token;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final message = await context.read<AuthProvider>().resetPassword(
          token: widget.token,
          newPassword: _passwordController.text,
          languageCode: languageCode,
        );
    if (!mounted) {
      return;
    }
    setState(() => _loading = false);
    if (message != null) {
      SeraSnackBar.showSuccess(context, message);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      final err = context.read<AuthProvider>().errorMessage;
      if (err != null) {
        SeraSnackBar.showError(context, err);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetPasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.resetPasswordSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: SeraColors.spacingLg),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: l10n.newPasswordLabel,
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? l10n.semanticsShowPassword
                          : l10n.semanticsHidePassword,
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        semanticLabel: _obscure
                            ? l10n.semanticsShowPassword
                            : l10n.semanticsHidePassword,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final password = value ?? '';
                    if (password.isEmpty) {
                      return l10n.passwordRequired;
                    }
                    if (password.length < 6) {
                      return l10n.passwordMinLength;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingMd),
                TextFormField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: l10n.confirmPasswordLabel,
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirm
                          ? l10n.semanticsShowPassword
                          : l10n.semanticsHidePassword,
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        semanticLabel: _obscureConfirm
                            ? l10n.semanticsShowPassword
                            : l10n.semanticsHidePassword,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return l10n.passwordMismatch;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingLg),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(l10n.resetPasswordSubmit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
