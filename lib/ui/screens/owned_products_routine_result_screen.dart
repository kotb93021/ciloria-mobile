import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/routine.dart';
import '../theme.dart';
import '../widgets/owned_products_routine_result.dart';

class OwnedProductsRoutineResultScreen extends StatelessWidget {
  const OwnedProductsRoutineResultScreen({
    super.key,
    required this.routine,
    this.personalizationSources = const [],
  });

  final Routine routine;
  final List<String> personalizationSources;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ownedProductsTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (personalizationSources.isNotEmpty) ...[
              Text(
                '${l10n.ownedProductsPersonalizedBy} ${personalizationSources.join(' · ')}',
                key: const Key('owned_products_personalized_by'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                      height: 1.35,
                    ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
            ],
            // Free build: missing essentials stay behind the chip only.
            OwnedProductsRoutineResultBody(
              routine: routine,
              autoShowDialog: false,
            ),
            const SizedBox(height: SeraColors.spacingLg),
            FilledButton.icon(
              key: const Key('owned_products_open_home'),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              icon: const Icon(Icons.home_outlined),
              label: Text(l10n.ownedProductsOpenOnHome),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
