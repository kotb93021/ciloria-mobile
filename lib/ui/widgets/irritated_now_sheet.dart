import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/clinic_maps_uri.dart';
import '../theme.dart';

/// Conservative guidance after a manual irritation signal.
///
/// TODO(expert-review): all guidance strings below need clinical review.
Future<void> showIrritatedNowGuidanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: SeraColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _IrritatedNowSheetBody(),
  );
}

class _IrritatedNowSheetBody extends StatelessWidget {
  const _IrritatedNowSheetBody();

  Future<void> _openClinic(BuildContext context) async {
    final l10n = context.l10n;
    final uri = buildDermatologyClinicMapsUri(isArabic: l10n.isArabic);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.routineSafetyClinicOpenFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final bullets = [
      l10n.irritationGuidanceNotDiagnosis,
      l10n.irritationGuidancePauseNewest,
      l10n.irritationGuidanceKeepSimple,
      l10n.irritationGuidanceReintroduce,
      l10n.irritationGuidanceRedFlags,
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.irritationGuidanceSheetTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.blushPinkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (final line in bullets) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SeraColors.textBody,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      line,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: SeraColors.textBody,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _openClinic(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.local_hospital_outlined),
              label: Text(l10n.routineSafetyFindClinicCta),
            ),
          ],
        ),
      ),
    );
  }
}
