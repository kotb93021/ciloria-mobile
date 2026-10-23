import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/locale_refresh.dart';
import '../theme.dart';

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.compact = false});

  final bool compact;

  Future<void> _setLocale(BuildContext context, String code) async {
    final language = context.read<LanguageProvider>();
    if (code == 'ar') {
      await language.setArabic();
    } else {
      await language.setEnglish();
    }
    if (!context.mounted) {
      return;
    }
    await refreshContentForLocale(context, code == 'ar' ? 'ar' : 'en');
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    if (compact) {
      return SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'ar', label: Text('عربي')),
          ButtonSegment(value: 'en', label: Text('EN')),
        ],
        selected: {language.locale.languageCode},
        onSelectionChanged: (selection) {
          _setLocale(context, selection.first);
        },
        style: const ButtonStyle(
          // ≥48×48 tap target (Material/Apple). Compact density was
          // shrinking the control to ~40px; padded + minSize keeps hits legal.
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(SeraColors.spacingSm + 2),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.languageLabel,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
            textAlign: TextAlign.start,
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      language.isArabic ? null : () => _setLocale(context, 'ar'),
                  child: Text(l10n.languageArabic),
                ),
              ),
              const SizedBox(width: SeraColors.spacingSm),
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      language.isArabic ? () => _setLocale(context, 'en') : null,
                  child: Text(l10n.languageEnglish),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
