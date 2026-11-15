import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/sensitivity_choice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';
import '../widgets/sensitivity_widgets.dart';
import '../widgets/sera_snackbar.dart';

/// PROMPT 55A — edit the sensitivity choice from Profile / the Home card.
/// Same 3 options as onboarding; the trigger chips appear for "specific".
class SensitivityEditScreen extends StatefulWidget {
  const SensitivityEditScreen({super.key});

  @override
  State<SensitivityEditScreen> createState() => _SensitivityEditScreenState();
}

class _SensitivityEditScreenState extends State<SensitivityEditScreen> {
  String? _mode;
  final Set<String> _triggers = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileProvider>();
    _mode = profile.sensitivityMode;
    _triggers.addAll(profile.sensitivityTriggers);
  }

  bool get _canSave {
    if (_saving || _mode == null) return false;
    if (_mode == kSensitivityModeSpecific && _triggers.isEmpty) return false;
    return true;
  }

  Future<void> _save() async {
    final mode = _mode;
    if (!_canSave || mode == null) return;
    final auth = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final token = auth.token;
    final l10n = context.l10n;
    final skinType =
        profileProvider.profile?['skin_type']?.toString().trim() ?? '';
    if (token == null || skinType.isEmpty) {
      SeraSnackBar.showError(context, l10n.sensitivityEditSaveFailed);
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    setState(() => _saving = true);
    final ok = await profileProvider.updateSkinAttributes(
      token: token,
      skinType: skinType,
      sensitivityLevel: legacySensitivityLevelForMode(mode),
      sensitivityMode: mode,
      sensitivityTriggers:
          mode == kSensitivityModeSpecific ? _triggers.toList() : const [],
      languageCode: languageCode,
    );
    if (!mounted) return;
    if (ok) {
      await profileProvider.markSensitivityChoiceMade(auth.userId);
      if (!mounted) return;
      SeraSnackBar.showSuccess(context, l10n.sensitivityEditSaved);
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _saving = false);
    SeraSnackBar.showError(
      context,
      profileProvider.errorMessage ?? l10n.sensitivityEditSaveFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.sensitivityEditTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: SeraColors.spacingLg,
                  vertical: SeraColors.spacingMd,
                ),
                children: [
                  SensitivityModeOptions(
                    mode: _mode,
                    onChanged: (mode) => setState(() => _mode = mode),
                  ),
                  if (_mode == kSensitivityModeSpecific) ...[
                    const SizedBox(height: SeraColors.spacingLg),
                    Text(
                      l10n.sensitivityTriggersTitle,
                      key: const Key('sensitivity_edit_triggers_title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: SeraColors.blushPinkDeep,
                      ),
                    ),
                    const SizedBox(height: SeraColors.spacingSm),
                    Text(
                      l10n.sensitivityTriggersSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: SeraColors.spacingMd),
                    SensitivityTriggerChips(
                      selected: _triggers,
                      onToggle: (code) => setState(() {
                        if (!_triggers.remove(code)) {
                          _triggers.add(code);
                        }
                      }),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SeraColors.spacingLg,
                SeraColors.spacingSm,
                SeraColors.spacingLg,
                SeraColors.spacingMd,
              ),
              child: FilledButton(
                key: const Key('sensitivity_edit_save'),
                onPressed: _canSave ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: SeraColors.blushPinkDeep,
                  foregroundColor: SeraColors.onPrimary,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.sensitivityEditSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
