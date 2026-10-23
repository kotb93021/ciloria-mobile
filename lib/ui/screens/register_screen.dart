import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';
import '../widgets/language_toggle.dart';
import '../widgets/sera_snackbar.dart';
import 'login_screen.dart';
import 'email_verification_pending_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    for (final c in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmPasswordController,
    ]) {
      c.addListener(_refreshSubmitState);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmPasswordController,
    ]) {
      c
        ..removeListener(_refreshSubmitState)
        ..dispose();
    }
    super.dispose();
  }

  void _refreshSubmitState() {
    final canSubmit = _nameController.text.trim().isNotEmpty &&
        _emailRegex.hasMatch(_emailController.text.trim()) &&
        _passwordController.text.length >= 6 &&
        _passwordController.text == _confirmPasswordController.text;
    if (canSubmit != _canSubmit) {
      setState(() => _canSubmit = canSubmit);
    }
  }

  String? _validateName(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.fullNameRequired;
    }
    return null;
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

  String? _validateConfirm(String? value, AppLocalizations l10n) {
    if (value != _passwordController.text) {
      return l10n.passwordMismatch;
    }
    return null;
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();

    profileProvider.reset();

    final success = await authProvider.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      languageCode: languageCode,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      if (mounted) {
        SeraSnackBar.showSuccess(context, context.l10n.registerSuccess);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => const EmailVerificationPendingScreen(),
          ),
          (route) => route.isFirst,
        );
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
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.semanticsBack,
          icon: Icon(
            Icons.arrow_back_rounded,
            semanticLabel: l10n.semanticsBack,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SeraColors.spacingLg,
              vertical: SeraColors.spacingSm,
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
                  Text(
                    l10n.registerWelcome,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: SeraColors.spacingSm),
                  Text(
                    l10n.registerSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: SeraColors.spacingLg),
                  Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l10n.fullNameLabel,
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          validator: (v) => _validateName(v, l10n),
                        ),
                        const SizedBox(height: SeraColors.spacingMd),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.emailLabel,
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: (v) => _validateEmail(v, l10n),
                        ),
                        const SizedBox(height: SeraColors.spacingMd),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? l10n.semanticsShowPassword
                                  : l10n.semanticsHidePassword,
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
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
                          validator: (v) => _validatePassword(v, l10n),
                        ),
                        const SizedBox(height: SeraColors.spacingMd),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (_canSubmit) {
                              _handleRegister();
                            }
                          },
                          decoration: InputDecoration(
                            labelText: l10n.confirmPasswordLabel,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? l10n.semanticsShowPassword
                                  : l10n.semanticsHidePassword,
                              onPressed: () {
                                setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                );
                              },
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
                          validator: (v) => _validateConfirm(v, l10n),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      final isLoading = authProvider.isLoading;
                      return FilledButton(
                        onPressed:
                            _canSubmit && !isLoading ? _handleRegister : null,
                        child: isLoading
                            ? SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : Text(l10n.registerButton),
                      );
                    },
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen(),
                        ),
                      );
                    },
                    child: Text(l10n.alreadyHaveAccount),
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
