import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/sensitivity_choice.dart';
import '../../models/skin_type_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/skin_type_copy.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';

class SkinTypeResultScreen extends StatefulWidget {
  const SkinTypeResultScreen({super.key, required this.result});

  final SkinTypeResult result;

  @override
  State<SkinTypeResultScreen> createState() => _SkinTypeResultScreenState();
}

class _SkinTypeResultScreenState extends State<SkinTypeResultScreen> {
  bool _saving = false;
  bool _saved = false;

  String _norm(String? value) => (value ?? '').trim().toLowerCase();

  Future<void> _save() async {
    if (_saving || _saved) {
      return;
    }
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }
    setState(() => _saving = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;
    // PROMPT 55A: the quiz maps to all / none only (high => all).
    final mode = sensitivityModeFromQuizLevel(widget.result.sensitivityLevel);
    final profileProvider = context.read<ProfileProvider>();
    final userId = context.read<AuthProvider>().userId;
    final ok = await profileProvider.updateSkinAttributes(
      token: token,
      skinType: widget.result.skinType,
      sensitivityLevel: legacySensitivityLevelForMode(mode),
      sensitivityMode: mode,
      sensitivityTriggers: const [],
      languageCode: languageCode,
    );
    if (ok) {
      await profileProvider.markSensitivityChoiceMade(userId);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _saved = ok;
    });
    if (ok) {
      SeraSnackBar.showSuccess(context, l10n.skinTypeSaved);
    } else {
      final err = context.read<ProfileProvider>().errorMessage;
      SeraSnackBar.showError(context, err ?? l10n.skinTypeSaveFailed);
    }
  }

  void _finish() {
    var pops = 0;
    Navigator.of(context).popUntil((route) {
      pops += 1;
      return pops >= 2 || route.isFirst;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final result = widget.result;
    final profile = context.watch<ProfileProvider>().profile;
    final previousType = _norm(profile?['skin_type']?.toString());
    final previousSens = _norm(profile?['sensitivity_level']?.toString());
    final newType = _norm(result.skinType);
    // PROMPT 55A: what actually gets saved (all => high, otherwise low).
    final savedLevel = legacySensitivityLevelForMode(
      sensitivityModeFromQuizLevel(result.sensitivityLevel),
    );
    final newSens = _norm(savedLevel);
    final hasPrevious = previousType.isNotEmpty;
    final differs = hasPrevious &&
        (previousType != newType ||
            (previousSens.isNotEmpty && previousSens != newSens));
    final matches = hasPrevious &&
        previousType == newType &&
        (previousSens.isEmpty || previousSens == newSens);

    final blurb = skinTypeResultBlurb(
      skinType: result.skinType,
      sensitivityLevel: result.sensitivityLevel,
      l10n: l10n,
    );

    final saveLabel = _saved
        ? l10n.skinTypeSavedShort
        : differs
            ? l10n.skinTypeConfirmUpdate
            : l10n.skinTypeSaveToProfile;

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.skinTypeResultTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingLg,
            SeraColors.spacingMd,
            SeraColors.spacingLg,
            SeraColors.spacingLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.all(SeraColors.spacingLg),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(SeraColors.radiusLg),
                      boxShadow: SeraColors.cardShadow,
                      border: Border.all(
                        color: SeraColors.blushPink.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Ciloria',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: SeraColors.sageGreenDeep,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: SeraColors.spacingMd),
                        _ResultRow(
                          label: l10n.profileSkinTypeTitle,
                          value: l10n.skinTypeShort(result.skinType),
                        ),
                        const SizedBox(height: SeraColors.spacingSm),
                        _ResultRow(
                          label: l10n.profileSensitivityTitle,
                          value: l10n.sensitivityLabel(savedLevel),
                        ),
                        if (result.source == 'visual' &&
                            result.confidence > 0) ...[
                          const SizedBox(height: SeraColors.spacingSm),
                          Text(
                            l10n.skinTypeConfidence(result.confidence),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SeraColors.textSecondary,
                            ),
                          ),
                        ],
                        if (differs) ...[
                          const SizedBox(height: SeraColors.spacingLg),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(SeraColors.spacingMd),
                            decoration: BoxDecoration(
                              color: SeraColors.blushPinkLight
                                  .withValues(alpha: 0.55),
                              borderRadius:
                                  BorderRadius.circular(SeraColors.radiusMd),
                              border: Border.all(
                                color: SeraColors.blushPink
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.skinTypeCompareTitle,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: SeraColors.sageGreenDeep,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: SeraColors.spacingSm),
                                Text(
                                  l10n.skinTypeComparePrevious(
                                    l10n.skinTypeShort(previousType),
                                    previousSens.isEmpty
                                        ? l10n.unspecified
                                        : l10n.sensitivityLabel(previousSens),
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: SeraColors.textBody,
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.skinTypeCompareNew(
                                    l10n.skinTypeShort(result.skinType),
                                    l10n.sensitivityLabel(savedLevel),
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: SeraColors.sageGreenDeep,
                                    fontWeight: FontWeight.w600,
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: SeraColors.spacingSm),
                                Text(
                                  l10n.skinTypeCompareHint,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: SeraColors.textSecondary,
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ] else if (matches) ...[
                          const SizedBox(height: SeraColors.spacingMd),
                          Text(
                            l10n.skinTypeMatchesProfile,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: SeraColors.sageGreenDeep,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: SeraColors.spacingLg),
                        Text(
                          blurb,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: SeraColors.textBody,
                            height: 1.65,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              if (!matches || differs)
                FilledButton(
                  onPressed: _saving || _saved ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: SeraColors.blushPinkDeep,
                    foregroundColor: SeraColors.onPrimary,
                    minimumSize: const Size.fromHeight(52),
                    disabledBackgroundColor:
                        SeraColors.blushPink.withValues(alpha: 0.4),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(saveLabel),
                ),
              if (!matches || differs)
                const SizedBox(height: SeraColors.spacingSm),
              TextButton(
                onPressed: _finish,
                child: Text(
                  differs && !_saved
                      ? l10n.skinTypeKeepPrevious
                      : l10n.skinTypeDone,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: SeraColors.sageGreenDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
