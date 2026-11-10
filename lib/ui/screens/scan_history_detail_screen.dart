import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_history_item.dart';
import '../../providers/profile_provider.dart';
import '../widgets/scan_report_body.dart';

class ScanHistoryDetailScreen extends StatelessWidget {
  const ScanHistoryDetailScreen({
    super.key,
    required this.item,
  });

  final ScanHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final skinType =
        context.watch<ProfileProvider>().profile?['skin_type']?.toString() ??
            '';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scanHistoryReportTitle),
      ),
      body: ScanReportBody(
        result: item.toAnalysisResult(),
        productLabel: item.titleFor(context.l10n),
        skinType: skinType,
      ),
    );
  }
}
