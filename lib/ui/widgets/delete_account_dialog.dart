import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Result of a delete-account submit attempt.
class DeleteAccountSubmitResult {
  const DeleteAccountSubmitResult.success()
      : success = true,
        errorMessage = null;

  const DeleteAccountSubmitResult.failure(this.errorMessage)
      : success = false;

  final bool success;
  final String? errorMessage;
}

typedef DeleteAccountSubmit =
    Future<DeleteAccountSubmitResult> Function(String password);

/// Confirmation dialog: password re-entry, loading, inline error.
/// Confirm stays disabled until the password field is non-empty.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({
    super.key,
    required this.onSubmit,
  });

  final DeleteAccountSubmit onSubmit;

  static Future<bool?> show(
    BuildContext context, {
    required DeleteAccountSubmit onSubmit,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(onSubmit: onSubmit),
    );
  }

  @override
  State<DeleteAccountDialog> createState() => DeleteAccountDialogState();
}

@visibleForTesting
class DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  var _submitting = false;
  String? _inlineError;
  var _hasPassword = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    final next = _passwordController.text.trim().isNotEmpty;
    if (next != _hasPassword) {
      setState(() => _hasPassword = next);
    }
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _passwordController.dispose();
    super.dispose();
  }

  bool get canConfirm => _hasPassword && !_submitting;

  Future<void> _submit() async {
    if (!canConfirm) {
      return;
    }
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    setState(() {
      _submitting = true;
      _inlineError = null;
    });
    final result = await widget.onSubmit(_passwordController.text);
    if (!mounted) {
      return;
    }
    if (result.success) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _submitting = false;
      _inlineError = result.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ciloria = context.sera;
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(
        l10n.profileDeleteAccountTitle,
        softWrap: true,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profileDeleteAccountBody,
                softWrap: true,
              ),
              const SizedBox(height: SeraColors.spacingMd),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_submitting,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.profileDeleteAccountPasswordLabel,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.profileDeleteAccountPasswordRequired;
                  }
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (canConfirm) {
                    _submit();
                  }
                },
              ),
              if (_inlineError != null) ...[
                const SizedBox(height: SeraColors.spacingSm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _inlineError!,
                    softWrap: true,
                    style: TextStyle(color: ciloria.warningRedText),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Semantics(
          button: true,
          label: l10n.cancel,
          child: TextButton(
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
            child: Text(l10n.cancel),
          ),
        ),
        Semantics(
          button: true,
          enabled: canConfirm,
          label: l10n.profileDeleteAccountConfirmCta,
          child: FilledButton(
            onPressed: canConfirm ? _submit : null,
            style: FilledButton.styleFrom(
              backgroundColor: ciloria.warningRedText,
              disabledBackgroundColor:
                  ciloria.warningRedText.withValues(alpha: 0.35),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white70,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    l10n.profileDeleteAccountConfirmCta,
                    softWrap: true,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
          ),
        ),
      ],
    );
  }
}
