import 'dart:io';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/treatment_course.dart';
import '../theme.dart';

class TreatmentCompareScreen extends StatelessWidget {
  const TreatmentCompareScreen({super.key, required this.course});

  final TreatmentCourse course;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final before = course.beforePhoto;
    final after = course.afterPhoto;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.treatmentCourseCompareTitle)),
      body: ListView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        children: [
          Text(
            course.courseTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              color: SeraColors.vipGoldDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${l10n.faceScanOverall}: ${course.baselineOverall}/10 → ${after?.overallScore ?? course.baselineOverall}/10',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: SeraColors.spacingMd),
          Row(
            children: [
              Expanded(
                child: _PhotoCard(
                  label: l10n.treatmentCourseBefore,
                  path: before?.imagePath,
                  score: before?.overallScore,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PhotoCard(
                  label: l10n.treatmentCourseAfter,
                  path: after?.imagePath,
                  score: after?.overallScore,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.label,
    required this.path,
    required this.score,
  });

  final String label;
  final String? path;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final file = path != null && path!.isNotEmpty ? File(path!) : null;
    final exists = file != null && file.existsSync();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              border: Border.all(
                color: SeraColors.vipGold.withValues(alpha: 0.5),
              ),
              color: SeraColors.blushPinkLight.withValues(alpha: 0.4),
            ),
            clipBehavior: Clip.antiAlias,
            child: exists
                ? Image.file(file, fit: BoxFit.cover)
                : const Center(child: Icon(Icons.image_not_supported_outlined)),
          ),
        ),
        if (score != null) ...[
          const SizedBox(height: 6),
          Text(
            '$score/10',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SeraColors.sageGreenDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}
