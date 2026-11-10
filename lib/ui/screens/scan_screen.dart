import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/scan_analysis_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_safety_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/scan_provider.dart';
import '../../utils/feature_gate.dart';
import '../theme.dart';
import '../widgets/scan_report_body.dart';
import 'scan_history_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  @override
  void initState() {
    super.initState();
    // Fresh session on every entry; previous results remain in scan history.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<ScanProvider>().reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scanTitle),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ScanHistoryScreen(),
                ),
              );
            },
            icon: const Icon(Icons.history_rounded),
            label: Text(l10n.scanHistoryOpen),
          ),
        ],
      ),
      body: Consumer<ScanProvider>(
        builder: (context, scanProvider, _) {
          if (scanProvider.isAnalyzing) {
            return _AnalyzingView(l10n: l10n);
          }
          if (scanProvider.analysisResult != null) {
            return _ResultView(result: scanProvider.analysisResult!);
          }
          if (scanProvider.failureKind != null ||
              (scanProvider.errorMessage != null &&
                  scanProvider.pickedImage != null)) {
            return _ScanErrorView(
              imageFile: scanProvider.pickedImage,
              message: scanProvider.errorMessage ?? l10n.scanAnalyzeError,
            );
          }
          if (scanProvider.pickedImage != null) {
            return _PreviewView(imageFile: scanProvider.pickedImage!);
          }
          return const _EmptyScanView();
        },
      ),
    );
  }
}

class _EmptyScanView extends StatelessWidget {
  const _EmptyScanView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.all(SeraColors.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: Icon(
              Icons.document_scanner_outlined,
              size: 72,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: SeraColors.spacingLg),
          Text(
            l10n.scanCaptureTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            l10n.scanCaptureSubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: () => context.read<ScanProvider>().pickFromCamera(),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l10n.scanCameraButton),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          OutlinedButton.icon(
            onPressed: () => context.read<ScanProvider>().pickFromGallery(),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.scanGalleryButton),
          ),
        ],
      ),
    );
  }
}

class _PreviewView extends StatelessWidget {
  const _PreviewView({required this.imageFile});

  final File imageFile;

  Future<void> _analyze(BuildContext context) async {
    final allowed = await ensurePremiumAccess(context);
    if (!allowed || !context.mounted) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final scanProvider = context.read<ScanProvider>();
    final profileProvider = context.read<ProfileProvider>();

    final success = await scanProvider.analyzeProduct(
      token,
      languageCode: languageCode,
    );
    if (!context.mounted) {
      return;
    }

    if (success) {
      await profileProvider.recordSuccessfulScan();
      if (context.mounted) {
        unawaited(
          context.read<RoutineSafetyProvider>().invalidateAfterScan(),
        );
        unawaited(
          context.read<PointsProvider>().refreshAndAnnounceDelta(
                label: context.l10n.pointsMissionLabel('scan_daily'),
                eventTypeHint: 'scan_daily',
              ),
        );
      }
      return;
    }

    // Failed scans do NOT call recordSuccessfulScan (quota stays intact).
    // Non-feature errors: _ScanErrorView is shown by the Consumer — no snackbar
    // that can be missed while the photo preview looks "stuck".
    final error = scanProvider.errorMessage;
    if (error != null &&
        (error.toUpperCase().contains('FEATURE_LOCKED') ||
            error.toUpperCase().contains('FEATURE_LIMIT'))) {
      await handleFeatureLockError(
        context,
        ApiException(
          error,
          statusCode: 403,
          featureCode: error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SeraColors.radiusLg),
              child: Image.file(
                imageFile,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          OutlinedButton(
            onPressed: () => context.read<ScanProvider>().clearImage(),
            child: Text(l10n.scanChangeImage),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          FilledButton(
            onPressed: () => _analyze(context),
            child: Text(l10n.scanStartButton),
          ),
        ],
      ),
    );
  }
}

class _ResultView extends StatefulWidget {
  const _ResultView({required this.result});

  final ScanAnalysisResult result;

  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  List<String> _suspectHits = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSuspectHits());
  }

  Future<void> _loadSuspectHits() async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final irritation = context.read<IrritationProvider>();
    if (token == null || irritation.suspectIngredients.isEmpty) {
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    try {
      final detail = await context.read<ScanHistoryProvider>().fetchScanDetail(
            token: token,
            scanId: widget.result.scanId,
            languageCode: languageCode,
          );
      if (!mounted || detail == null) {
        return;
      }
      final hits =
          irritation.suspectsInIngredients(detail.ingredientsText);
      if (hits.isNotEmpty) {
        setState(() => _suspectHits = hits);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final skinType =
        context.watch<ProfileProvider>().profile?['skin_type']?.toString() ??
            '';
    return ScanReportBody(
      result: widget.result,
      skinType: skinType,
      personalSuspectHits: _suspectHits,
      footer: OutlinedButton.icon(
        onPressed: () => context.read<ScanProvider>().clearImage(),
        icon: const Icon(Icons.refresh_rounded),
        label: Text(l10n.scanAnotherProduct),
      ),
    );
  }
}

class _AnalyzingView extends StatelessWidget {
  const _AnalyzingView({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SeraColors.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: SeraColors.blushPinkDeep),
            const SizedBox(height: SeraColors.spacingLg),
            Text(
              l10n.scanAnalyzing,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.darkSage,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              l10n.scanAnalyzingProgressHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanErrorView extends StatelessWidget {
  const _ScanErrorView({
    required this.message,
    this.imageFile,
  });

  final String message;
  final File? imageFile;

  Future<void> _retry(BuildContext context) async {
    final scan = context.read<ScanProvider>();
    scan.clearError();
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null || scan.pickedImage == null) {
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final success = await scan.analyzeProduct(
      token,
      languageCode: languageCode,
    );
    if (!context.mounted) {
      return;
    }
    if (success) {
      await context.read<ProfileProvider>().recordSuccessfulScan();
      if (context.mounted) {
        unawaited(
          context.read<RoutineSafetyProvider>().invalidateAfterScan(),
        );
        unawaited(
          context.read<PointsProvider>().refreshAndAnnounceDelta(
                label: context.l10n.pointsMissionLabel('scan_daily'),
                eventTypeHint: 'scan_daily',
              ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scan = context.read<ScanProvider>();

    return Padding(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageFile != null) ...[
            Expanded(
              flex: 2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SeraColors.radiusLg),
                child: Opacity(
                  opacity: 0.55,
                  child: Image.file(
                    imageFile!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
                ),
              ),
            ),
            const SizedBox(height: SeraColors.spacingMd),
          ] else
            const Spacer(),
          const Icon(
            Icons.error_outline_rounded,
            size: 40,
            color: SeraColors.blushPinkDeep,
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: SeraColors.textBody,
              height: 1.4,
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: () => unawaited(_retry(context)),
            child: Text(l10n.scanTryAgain),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          OutlinedButton(
            onPressed: () => scan.clearImage(),
            child: Text(l10n.scanPickAnotherPhoto),
          ),
        ],
      ),
    );
  }
}
