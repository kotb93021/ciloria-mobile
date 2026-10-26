import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/locale_refresh.dart';
import '../theme.dart';
import 'language_list.dart';

/// Profile: full language list. Login (compact): opens the same list in a sheet.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    if (compact) {
      return Semantics(
        button: true,
        label: l10n.languageLabel,
        child: OutlinedButton.icon(
          onPressed: () => showLanguagePickerSheet(context),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: const Icon(Icons.language_rounded, size: 20),
          label: Text(
            language.currentLanguage.nativeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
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
          LanguageList(
            selectedCode: language.locale.languageCode,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            onSelectAvailable: (lang) async {
              await language.setAppLanguage(lang);
              if (!context.mounted) {
                return;
              }
              await refreshContentForLocale(context, lang.code);
            },
            onTapUnavailable: (_) => showLanguageComingSoonMessage(context),
          ),
        ],
      ),
    );
  }
}
