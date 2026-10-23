import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';

/// In-app support form — sends to support@ciloria.com via SendGrid (no Zoho).
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  final _emailController = TextEditingController();
  bool _loading = false;
  bool _sent = false;
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final email = context.read<AuthProvider>().email;
      if (email != null && email.isNotEmpty && _emailController.text.isEmpty) {
        _emailController.text = email;
      }
    });
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) {
        return;
      }
      setState(() {
        _appVersion = '${info.version}+${info.buildNumber}';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _appVersion = '1.0.0');
      }
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }

    setState(() => _loading = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;

    try {
      final response = await ApiService().submitSupportRequest(
        token: token,
        subject: _subjectController.text.trim(),
        body: _bodyController.text.trim(),
        contactEmail: _emailController.text.trim(),
        appVersion: _appVersion ?? '',
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _sent = true;
      });
      final message = response['message']?.toString();
      SeraSnackBar.showSuccess(
        context,
        message ?? l10n.supportSuccessMessage,
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      SeraSnackBar.showError(context, error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      SeraSnackBar.showError(context, l10n.supportSendError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tier = context.watch<ProfileProvider>().subscriptionTier;

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.supportTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.supportSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: SeraColors.spacingLg),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.supportEmailLabel,
                    filled: true,
                    fillColor: SeraColors.inputFill,
                  ),
                  validator: (value) {
                    final v = (value ?? '').trim();
                    if (v.isEmpty || !v.contains('@')) {
                      return l10n.supportEmailInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingMd),
                TextFormField(
                  controller: _subjectController,
                  textInputAction: TextInputAction.next,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: l10n.supportSubjectLabel,
                    filled: true,
                    fillColor: SeraColors.inputFill,
                    counterText: '',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length < 3) {
                      return l10n.supportSubjectInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingMd),
                TextFormField(
                  controller: _bodyController,
                  minLines: 5,
                  maxLines: 10,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: l10n.supportBodyLabel,
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: SeraColors.inputFill,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length < 10) {
                      return l10n.supportBodyInvalid;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: SeraColors.spacingSm),
                Text(
                  l10n.supportMetaHint(
                    tier.storageValue,
                    _appVersion ?? '…',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SeraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: SeraColors.spacingLg),
                if (_sent)
                  Container(
                    padding: const EdgeInsets.all(SeraColors.spacingMd),
                    decoration: BoxDecoration(
                      color: SeraColors.sageGreenLight,
                      borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                    ),
                    child: Text(
                      l10n.supportSuccessMessage,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.sageGreenDeep,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: SeraColors.blushPinkDeep,
                      foregroundColor: SeraColors.onPrimary,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.supportSendButton),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
