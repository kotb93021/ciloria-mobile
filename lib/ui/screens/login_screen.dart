import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../theme.dart';
import '../widgets/language_toggle.dart';
import '../widgets/sera_snackbar.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_refreshSubmitState);
    _passwordController.addListener(_refreshSubmitState);
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_refreshSubmitState)
      ..dispose();
    _passwordController
      ..removeListener(_refreshSubmitState)
      ..dispose();
    super.dispose();
  }

  void _refreshSubmitState() {
    final canSubmit = _isInputValid(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (canSubmit != _canSubmit) {
      setState(() => _canSubmit = canSubmit);
    }
  }

  bool _isInputValid({required String email, required String password}) {
    return _emailRegex.hasMatch(email.trim()) && password.length >= 6;
  }

  String? _validateEmail(String? value, AppLocalizations l10n) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return l10n.emailRequired;
    }
    if (!_emailRegex.hasMatch(email)) {
      return l10n.emailInvalid;
    }
    return null;
  }

  String? _validatePassword(String? value, AppLocalizations l10n) {
    final password = value ?? '';
    if (password.isEmpty) {
      return l10n.passwordRequired;
    }
    if (password.length < 6) {
      return l10n.passwordMinLength;
    }
    return null;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      languageCode: languageCode,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      // AuthGate will load the profile once for the new token.
      // Avoid a second parallel /profile call that can race and force logout.
      if (mounted) {
        SeraSnackBar.showSuccess(context, context.l10n.loginSuccess);
      }
      return;
    }

    final error = authProvider.errorMessage;
    if (error != null) {
      SeraSnackBar.showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SeraColors.spacingLg,
              vertical: SeraColors.spacingMd,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguageToggle(compact: true),
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  Center(
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 120,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(height: SeraColors.spacingLg),
                  Text(
                    l10n.loginWelcome,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: SeraColors.spacingSm),
                  Text(
                    l10n.loginSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: SeraColors.spacingXl),
                  Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.emailLabel,
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: (value) => _validateEmail(value, l10n),
                        ),
                        const SizedBox(height: SeraColors.spacingMd),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (_canSubmit) {
                              _handleLogin();
                            }
                          },
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? l10n.semanticsShowPassword
                                  : l10n.semanticsHidePassword,
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                semanticLabel: _obscurePassword
                                    ? l10n.semanticsShowPassword
                                    : l10n.semanticsHidePassword,
                              ),
                            ),
                          ),
                          validator: (value) => _validatePassword(value, l10n),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        );
                      },
                      child: Text(l10n.forgotPasswordLink),
                    ),
                  ),
                  const SizedBox(height: SeraColors.spacingSm),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      final isLoading = authProvider.isLoading;

                      return FilledButton(
                        onPressed: _canSubmit && !isLoading ? _handleLogin : null,
                        child: isLoading
                            ? SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : Text(l10n.loginButton),
                      );
                    },
                  ),
                  const SizedBox(height: SeraColors.spacingSm),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: Text.rich(
                      TextSpan(
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: SeraColors.blushPinkDeep,
                        ),
                        children: [
                          TextSpan(text: l10n.noAccountYetPrefix),
                          TextSpan(
                            text: l10n.noAccountYetSignUp,
                            style: const TextStyle(
                              decoration: TextDecoration.underline,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
