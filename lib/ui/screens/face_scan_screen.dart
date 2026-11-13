import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/care_course.dart';
import '../../models/chat_models.dart';
import '../../models/face_scan_result.dart';
import '../../models/subscription_tier.dart';
import '../../models/treatment_course.dart';
import '../../providers/auth_provider.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/treatment_course_provider.dart';
import '../../utils/chat_context_builders.dart';
import '../../utils/feature_gate.dart';
import '../../utils/skin_age_copy.dart';
import '../theme.dart';
import '../widgets/care_course_cta_row.dart';
import '../widgets/chat_entry_button.dart';
import '../widgets/ciloria_live_face_scan.dart';
import '../widgets/feature_gate_widget.dart';
import 'care_course_screen.dart';
import 'treatment_compare_screen.dart';

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  final _scrollController = ScrollController();
  final _resultKey = GlobalKey();

  /// Bumped to remount [CiloriaLiveFaceScan] for a fresh live session.
  int _liveSession = 0;

  File? _image;
  bool _analyzing = false;
  FaceScanResult? _result;
  List<FaceScanResult> _history = const [];
  TreatmentCourse? _suggestedCourse;
  bool _courseLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final allowed = await ensureStandardAccess(context);
    if (!allowed || !mounted) {
      if (mounted) {
        Navigator.of(context).maybePop();
      }
      return;
    }
    final auth = context.read<AuthProvider>();
    final userId = auth.userId;
    await context.read<TreatmentCourseProvider>().load(userId);
    await context.read<CareCourseProvider>().load(
          userId,
          token: auth.token,
          languageCode: context.read<LanguageProvider>().locale.languageCode,
          countryCode: auth.countryCode,
        );
    await _loadHistory();
  }

  Future<void> _loadHistory() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    try {
      final rows = await ApiService().fetchFaceScanHistory(
        token: token,
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _history = rows.map(FaceScanResult.fromJson).toList();
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isFeatureLocked) {
        await handleFeatureLockError(context, error);
      }
    } catch (_) {}
  }

  Future<void> _scrollToResult() async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final target = _scrollController.position.maxScrollExtent;
    await _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _onLiveCaptured(File image) async {
    if (_analyzing) {
      return;
    }

    final allowed = await ensureStandardAccess(context);
    if (!allowed || !mounted) {
      return;
    }

    setState(() {
      _image = image;
      _result = null;
      _suggestedCourse = null;
      _analyzing = true;
    });

    final token = context.read<AuthProvider>().token;
    if (token == null) {
      if (mounted) {
        setState(() => _analyzing = false);
      }
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;
    final courseProvider = context.read<TreatmentCourseProvider>();

    // Keep "Analyzing…" visible for a short beat so capture feels intentional.
    final stopwatch = Stopwatch()..start();

    try {
      final json = await ApiService().analyzeFaceScan(
        token: token,
        imageFile: image,
        languageCode: languageCode,
      );
      final remaining = 2500 - stopwatch.elapsedMilliseconds;
      if (remaining > 0) {
        await Future<void>.delayed(Duration(milliseconds: remaining));
      }
      if (!mounted) {
        return;
      }
      final result = FaceScanResult.fromJson(json);
      setState(() => _result = result);
      await courseProvider.recordCheckIn(imageFile: image, result: result);
      await _loadHistory();
      if (mounted) {
        final history = List<FaceScanResult>.from(_history);
        await context.read<IrritationProvider>().evaluateFaceScan(
              latest: result,
              history: history,
            );
        unawaited(
          context.read<PointsProvider>().refreshAndAnnounceDelta(
                label: context.l10n.pointsMissionLabel('scan_daily'),
                eventTypeHint: 'scan_daily',
              ),
        );
      }
      await _scrollToResult();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isFeatureLocked) {
        await handleFeatureLockError(context, error);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
      _restartLiveScan();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.faceScanError)),
        );
        _restartLiveScan();
      }
    } finally {
      if (mounted) {
        setState(() => _analyzing = false);
      }
    }
  }

  void _restartLiveScan() {
    setState(() {
      _image = null;
      _result = null;
      _suggestedCourse = null;
      _liveSession++;
    });
  }

  Future<void> _startCareCourseFromServer(CareCourseKind kind) async {
    final auth = context.read<AuthProvider>();
    final userId = auth.userId;
    final token = auth.token;
    if (userId == null || token == null) return;

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final care = context.read<CareCourseProvider>();
    try {
      await care.startFromServer(
        userId: userId,
        token: token,
        languageCode: languageCode,
        countryCode: auth.countryCode,
        courseType: kind.name,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const CareCourseScreen(),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.errorInvalidServerResponse)),
      );
    }
  }

  Future<void> _startTreatmentCourse() async {
    final result = _result;
    final image = _image;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final userId = auth.userId;
    if (result == null || image == null || token == null || userId == null) {
      return;
    }

    final vip = await ensureVipAccess(context);
    if (!vip || !mounted) {
      return;
    }

    setState(() => _courseLoading = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;

    try {
      final course = await context.read<TreatmentCourseProvider>().startCourse(
            userId: userId,
            token: token,
            result: result,
            imageFile: image,
            languageCode: languageCode,
            countryCode: auth.countryCode,
          );
      if (!mounted) {
        return;
      }
      setState(() => _suggestedCourse = course);
      await _scrollToResult();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isFeatureLocked) {
        await handleFeatureLockError(context, error);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.treatmentCourseError)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _courseLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final result = _result;
    final profile = context.watch<ProfileProvider>().profile;
    final chronologicalAge =
        chronologicalAgeFromBirthDate(profile?['birth_date']);
    final activeTreatment = context.watch<TreatmentCourseProvider>().course;
    final careActive =
        context.watch<CareCourseProvider>().hasActiveCourse;
    final showCareCta = result != null && !careActive;
    final showVipTreatmentCta = result != null &&
        result.overallScore < 8 &&
        _suggestedCourse == null &&
        !(activeTreatment?.isActive ?? false);
    final showLive = result == null && !_analyzing;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.faceScanTitle)),
      body: FeatureGateWidget(
        requiredTier: SubscriptionTier.standard,
        showLockBadge: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(SeraColors.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.faceScanSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              if (activeTreatment != null &&
                  activeTreatment.canShowBeforeAfter) ...[
                OutlinedButton.icon(
                  key: const Key('face_scan_treatment_compare'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            TreatmentCompareScreen(course: activeTreatment),
                      ),
                    );
                  },
                  icon: const Icon(Icons.compare_outlined),
                  label: Text(l10n.treatmentCourseCompareTitle),
                ),
                const SizedBox(height: SeraColors.spacingMd),
              ],
              if (showLive)
                CiloriaLiveFaceScan(
                  key: ValueKey<int>(_liveSession),
                  enabled: !_analyzing,
                  onCaptured: _onLiveCaptured,
                )
              else ...[
                AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Container(
                    decoration: BoxDecoration(
                      color: SeraColors.blushPinkLight.withValues(alpha: 0.45),
                      borderRadius:
                          BorderRadius.circular(SeraColors.radiusLg),
                      border: Border.all(
                        color: SeraColors.blushPink.withValues(alpha: 0.5),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_image != null)
                          Image.file(
                            _image!,
                            fit: BoxFit.cover,
                            cacheWidth: (MediaQuery.of(context).size.width *
                                    MediaQuery.of(context).devicePixelRatio)
                                .round(),
                            cacheHeight: (MediaQuery.of(context).size.width *
                                    4 /
                                    3 *
                                    MediaQuery.of(context).devicePixelRatio)
                                .round(),
                          )
                        else
                          const ColoredBox(color: SeraColors.blushPinkLight),
                        if (_analyzing)
                          ColoredBox(
                            color: Colors.black.withValues(alpha: 0.35),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(
                                    color: SeraColors.blushPinkDeep,
                                  ),
                                  const SizedBox(height: SeraColors.spacingMd),
                                  Text(
                                    l10n.faceScanAnalyzing,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      color: SeraColors.onPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (result != null) ...[
                const SizedBox(height: SeraColors.spacingMd),
                OutlinedButton.icon(
                  onPressed: _analyzing ? null : _restartLiveScan,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.faceScanRetryLive),
                ),
                const SizedBox(height: SeraColors.spacingLg),
                KeyedSubtree(
                  key: _resultKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ScoreRow(
                        label: l10n.faceScanOverall,
                        score: result.overallScore,
                        highlight: true,
                      ),
                      if (result.estimatedSkinAge > 0) ...[
                        const SizedBox(height: SeraColors.spacingSm),
                        _SkinAgeCard(
                          estimatedAge: result.estimatedSkinAge,
                          message: skinAgeSupportMessage(
                            estimatedSkinAge: result.estimatedSkinAge,
                            chronologicalAge: chronologicalAge,
                            l10n: l10n,
                          ),
                          label: l10n.faceScanSkinAgeLabel,
                          valueLabel: l10n.faceScanSkinAgeValue(
                            result.estimatedSkinAge,
                          ),
                        ),
                      ],
                      _ScoreRow(
                        label: l10n.faceScanAcne,
                        score: result.acneScore,
                      ),
                      _ScoreRow(
                        label: l10n.faceScanPigmentation,
                        score: result.pigmentationScore,
                      ),
                      _ScoreRow(
                        label: l10n.faceScanRadiance,
                        score: result.radianceScore,
                      ),
                      const SizedBox(height: SeraColors.spacingMd),
                      Text(result.summary, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        result.advice,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: SeraColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      if (showCareCta) ...[
                        const SizedBox(height: SeraColors.spacingMd),
                        CareCourseCtaRow(
                          score: result.overallScore,
                          active: careActive,
                          onStartCare: () =>
                              _startCareCourseFromServer(CareCourseKind.care),
                          onStartMaintenance: () =>
                              _startCareCourseFromServer(
                            CareCourseKind.maintenance,
                          ),
                        ),
                      ],
                      if (showVipTreatmentCta) ...[
                        const SizedBox(height: SeraColors.spacingSm),
                        TextButton(
                          onPressed:
                              _courseLoading ? null : _startTreatmentCourse,
                          child: _courseLoading
                              ? Text(l10n.treatmentCourseLoading)
                              : Text(l10n.treatmentCourseStartCta),
                        ),
                      ],
                      if (_suggestedCourse != null) ...[
                        const SizedBox(height: SeraColors.spacingMd),
                        _CoursePlanCard(course: _suggestedCourse!),
                      ],
                      const SizedBox(height: SeraColors.spacingMd),
                      ChatEntryButton(
                        source: ChatSource.faceScan,
                        contextId: result.faceScanId > 0
                            ? result.faceScanId
                            : null,
                        chatContext: buildFaceScanChatContext(
                          faceScanId: result.faceScanId,
                        ),
                        onOpenContextSource: () async {
                          if (!context.mounted) return false;
                          Navigator.of(context).pop();
                          return true;
                        },
                        label: l10n.chatAskAboutFaceScan,
                      ),
                    ],
                  ),
                ),
              ],
              if (_history.isNotEmpty) ...[
                const SizedBox(height: SeraColors.spacingLg),
                Text(
                  l10n.faceScanHistoryTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: SeraColors.blushPinkDeep,
                  ),
                ),
                const SizedBox(height: SeraColors.spacingSm),
                ..._history.take(5).map(
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: SeraColors.sageGreenLight,
                          child: Text('${item.overallScore}'),
                        ),
                        title: Text(item.summary),
                        subtitle: Text(
                          item.scanDate.toLocal().toString().split('.').first,
                        ),
                      ),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CoursePlanCard extends StatelessWidget {
  const _CoursePlanCard({required this.course});

  final TreatmentCourse course;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.sageGreenLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.sageGreenDeep.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            course.courseTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              color: SeraColors.sageGreenDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (course.focus.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              course.focus,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: SeraColors.spacingMd),
          Text(
            l10n.treatmentCourseProductsTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            softWrap: true,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          ...course.products.map(
            (product) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.brand} · ${product.productName}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: SeraColors.sageGreenDeep,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.reason,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkinAgeCard extends StatelessWidget {
  const _SkinAgeCard({
    required this.estimatedAge,
    required this.message,
    required this.label,
    required this.valueLabel,
  });

  final int estimatedAge;
  final String message;
  final String label;
  final String valueLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: SeraColors.spacingSm),
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.blushPinkLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.blushPink.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.sageGreenDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                valueLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: SeraColors.blushPinkDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.textBody,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.score,
    this.highlight = false,
  });

  final String label;
  final int score;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
          Text(
            '$score/10',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: highlight
                      ? SeraColors.blushPinkDeep
                      : SeraColors.sageGreenDeep,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
