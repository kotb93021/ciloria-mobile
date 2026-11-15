import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// PROMPT 55B — the ONE note card on a scan report: a short paragraph about
/// her skin. No labels, no look-for lists, no scan CTA.
class PersonalNoteCard extends StatelessWidget {
  const PersonalNoteCard({super.key, required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final text = note.trim();
    if (text.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: l10n.scanPersonalNoteTitle,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colorScheme.primaryContainer.withValues(alpha: 0.85),
              colorScheme.secondaryContainer.withValues(alpha: 0.5),
            ],
          ),
          borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.scanPersonalNoteTitle,
              key: const Key('scan_personal_note_title'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
              softWrap: true,
              maxLines: 3,
            ),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              text,
              key: const Key('scan_personal_note_text'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textBody,
                height: 1.5,
              ),
              softWrap: true,
            ),
          ],
        ),
      ),
    );
  }
}
