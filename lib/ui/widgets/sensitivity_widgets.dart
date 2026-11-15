import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/sensitivity_choice.dart';
import '../theme.dart';

/// PROMPT 55A — shared by onboarding and the profile sensitivity editor.
class SensitivityChoiceCard extends StatelessWidget {
  const SensitivityChoiceCard({
    super.key,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ciloria = context.sera;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        padding: const EdgeInsets.all(SeraColors.spacingLg),
        decoration: BoxDecoration(
          color: selected ? SeraColors.lightPink : ciloria.cardFill,
          borderRadius: BorderRadius.circular(SeraColors.radiusMd),
          border: Border.all(
            color: selected ? SeraColors.primaryPink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.titleLarge?.copyWith(
                color: selected
                    ? SeraColors.blushPinkDeep
                    : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            if (subtitle.isNotEmpty)
              Text(subtitle, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The three sensitivity options: all / none / specific.
class SensitivityModeOptions extends StatelessWidget {
  const SensitivityModeOptions({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final String? mode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        SensitivityChoiceCard(
          key: const Key('sensitivity_option_all'),
          label: l10n.sensitivityAllTitle,
          subtitle: l10n.sensitivityAllSub,
          selected: mode == kSensitivityModeAll,
          onTap: () => onChanged(kSensitivityModeAll),
        ),
        const SizedBox(height: SeraColors.spacingMd),
        SensitivityChoiceCard(
          key: const Key('sensitivity_option_none'),
          label: l10n.sensitivityNoneTitle,
          subtitle: l10n.sensitivityNoneSub,
          selected: mode == kSensitivityModeNone,
          onTap: () => onChanged(kSensitivityModeNone),
        ),
        const SizedBox(height: SeraColors.spacingMd),
        SensitivityChoiceCard(
          key: const Key('sensitivity_option_specific'),
          label: l10n.sensitivitySpecificTitle,
          subtitle: l10n.sensitivitySpecificSub,
          selected: mode == kSensitivityModeSpecific,
          onTap: () => onChanged(kSensitivityModeSpecific),
        ),
      ],
    );
  }
}

/// Multi-select chips — exactly the 5 trigger codes, in order.
class SensitivityTriggerChips extends StatelessWidget {
  const SensitivityTriggerChips({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final code in kSensitivityTriggerCodes)
          FilterChip(
            key: Key('sensitivity_trigger_$code'),
            label: Text(l10n.sensitivityTriggerLabel(code)),
            selected: selected.contains(code),
            onSelected: (_) => onToggle(code),
            showCheckmark: true,
            checkmarkColor: SeraColors.blushPinkDeep,
            selectedColor: SeraColors.lightPink,
            backgroundColor: context.sera.cardFill,
            labelStyle: theme.textTheme.bodyMedium?.copyWith(
              color: selected.contains(code)
                  ? SeraColors.blushPinkDeep
                  : theme.colorScheme.onSurface,
            ),
            side: BorderSide(
              color: selected.contains(code)
                  ? SeraColors.primaryPink
                  : SeraColors.blushPink.withValues(alpha: 0.45),
              width: selected.contains(code) ? 2 : 1,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: SeraColors.spacingSm,
              vertical: SeraColors.spacingSm,
            ),
          ),
      ],
    );
  }
}
