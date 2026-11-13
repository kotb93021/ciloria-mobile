import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_history_item.dart';
import '../../providers/profile_provider.dart';
import '../widgets/scan_report_body.dart';
import 'scan_screen.dart';

class ScanHistoryDetailScreen extends StatelessWidget {
  const ScanHistoryDetailScreen({
    super.key,
    required this.item,
  });

  final ScanHistoryItem item;

  void _openScanner(BuildContext context, {bool withTip = false}) {
    if (withTip) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(content: Text(context.l10n.scanIngredientListTip)),
      );
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final skinType =
        context.watch<ProfileProvider>().profile?['skin_type']?.toString() ??
            '';
    final result = item.toAnalysisResult();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scanHistoryReportTitle),
      ),
      body: ScanReportBody(
        result: result,
        productLabel: item.titleFor(context.l10n),
        skinType: skinType,
        onScanIngredientList: () => _openScanner(context, withTip: true),
        footer: result.hidesScore
            ? OutlinedButton.icon(
                onPressed: () => _openScanner(context),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.scanAnotherProduct),
              )
            : null,
      ),
    );
  }
}
