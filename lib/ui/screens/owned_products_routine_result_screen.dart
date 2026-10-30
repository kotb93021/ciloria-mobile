import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/routine.dart';
import '../theme.dart';
import '../widgets/owned_products_routine_result.dart';

class OwnedProductsRoutineResultScreen extends StatelessWidget {
  const OwnedProductsRoutineResultScreen({
    super.key,
    required this.routine,
  });

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ownedProductsTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: OwnedProductsRoutineResultBody(routine: routine),
      ),
    );
  }
}
