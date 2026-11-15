import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/sensitivity_choice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../screens/sensitivity_edit_screen.dart';
import '../theme.dart';

/// PROMPT 55A — one-time Home card for girls whose mode is "all" and who
/// have not seen the new 3-way choice yet. Dismissal (or saving any choice)
/// is persisted per user in SharedPreferences via [ProfileProvider].
class SensitivityNewChoiceCard extends StatefulWidget {
  const SensitivityNewChoiceCard({super.key});

  @override
  State<SensitivityNewChoiceCard> createState() =>
      _SensitivityNewChoiceCardState();
}

class _SensitivityNewChoiceCardState extends State<SensitivityNewChoiceCard> {
  bool _stateRequested = false;

  void _ensureStateLoaded(ProfileProvider profile) {
    if (_stateRequested || profile.sensitivityMode != kSensitivityModeAll) {
      return;
    }
    _stateRequested = true;
    final userId = context.read<AuthProvider>().userId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      profile.loadSensitivityCardState(userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    _ensureStateLoaded(profile);
    if (!profile.showSensitivityCard) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingSm,
        SeraColors.spacingMd,
        0,
      ),
      child: Container(
        key: const Key('sensitivity_new_choice_card'),
        width: double.infinity,
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        decoration: BoxDecoration(
          color: SeraColors.blushPinkLight.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(SeraColors.radiusMd),
          border: Border.all(
            color: SeraColors.primaryPink.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.homeSensitivityCardBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textBody,
                height: 1.45,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm + 2),
            Wrap(
              spacing: SeraColors.spacingSm,
              runSpacing: SeraColors.spacingSm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  key: const Key('sensitivity_card_edit'),
                  onPressed: () {
                    Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => const SensitivityEditScreen(),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: SeraColors.blushPinkDeep,
                    foregroundColor: SeraColors.onPrimary,
                  ),
                  child: Text(l10n.homeSensitivityCardEdit),
                ),
                TextButton(
                  key: const Key('sensitivity_card_later'),
                  onPressed: () => profile.dismissSensitivityCard(),
                  child: Text(l10n.homeSensitivityCardLater),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
