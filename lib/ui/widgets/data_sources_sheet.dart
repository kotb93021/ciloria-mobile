import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Profile footer row → sheet with data attribution and the permanent
/// not-a-diagnosis line (keeps ODbL attribution off the scan report).
class DataSourcesRow extends StatelessWidget {
  const DataSourcesRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: TextButton.icon(
        key: const Key('profile_data_sources_row'),
        onPressed: () => showDataSourcesSheet(context),
        icon: const Icon(Icons.info_outline, size: 18),
        label: Text(l10n.profileDataSources),
        style: TextButton.styleFrom(
          foregroundColor: SeraColors.textSecondary,
          minimumSize: const Size(48, 40),
        ),
      ),
    );
  }
}

Future<void> showDataSourcesSheet(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          key: const Key('data_sources_sheet'),
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingLg,
            0,
            SeraColors.spacingLg,
            SeraColors.spacingLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.profileDataSources,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              Text(
                l10n.dataSourcesProductData,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textBody,
                ),
              ),
              const SizedBox(height: SeraColors.spacingSm + 2),
              Text(
                l10n.irritationGuidanceNotDiagnosis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
