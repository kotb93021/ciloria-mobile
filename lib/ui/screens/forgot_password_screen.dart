import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sent = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final message = await context.read<AuthProvider>().forgotPassword(
          email: _emailController.text.trim(),
          languageCode: languageCode,
        );
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = false;
      _sent = true;
    });
    if (message != null) {
      SeraSnackBar.showSuccess(context, message);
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
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.forgotPasswordSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: SeraColors.spacingLg),
                TextFormField(
                  controller: _emailController,
                  enabled: !_sent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: l10n.emailLabel),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) {
                      return l10n.emailRequired;
                    }
                    if (!_emailRegex.hasMatch(email)) {
                      return l10n.emailInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingLg),
                if (_sent)
                  Container(
                    padding: const EdgeInsets.all(SeraColors.spacingMd),
                    decoration: BoxDecoration(
                      color: SeraColors.sageGreenLight.withValues(alpha: 0.7),
                      borderRadius:
                          BorderRadius.circular(SeraColors.radiusMd),
                    ),
                    child: Text(
                      l10n.forgotPasswordSentMessage,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(l10n.forgotPasswordSubmit),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
