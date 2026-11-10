import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../theme.dart';
import 'language_list.dart';

/// Single Profile language entry: globe + current language → available-only sheet.
class ProfileLanguageRow extends StatelessWidget {
  const ProfileLanguageRow({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final current = language.currentLanguage;

    return Semantics(
      button: true,
      label: '${l10n.languageLabel}: ${current.nativeName}',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.language_rounded, color: colorScheme.primary),
        title: Text(l10n.languageLabel),
        subtitle: Text(current.nativeName),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => showLanguagePickerSheet(
          context,
          availableOnly: true,
        ),
      ),
    );
  }
}
