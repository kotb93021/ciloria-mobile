import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/color_analysis_result.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/color_palette_templates.dart';
import '../../utils/feature_gate.dart';
import '../theme.dart';
import '../widgets/feature_gate_widget.dart';

class ColorAnalysisScreen extends StatefulWidget {
  const ColorAnalysisScreen({super.key});

  @override
  State<ColorAnalysisScreen> createState() => _ColorAnalysisScreenState();
}

class _ColorAnalysisScreenState extends State<ColorAnalysisScreen> {
  final _picker = ImagePicker();
  final _scrollController = ScrollController();
  final _cardKey = GlobalKey();

  File? _image;
  bool _analyzing = false;
  bool _sharing = false;
  ColorAnalysisResult? _result;
  bool _lowConfidence = false;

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
    }
  }

  Future<void> _pick(ImageSource source) async {
    final photo = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      preferredCameraDevice: CameraDevice.front,
    );
    if (photo == null) {
      return;
    }
    setState(() {
      _image = File(photo.path);
      _result = null;
      _lowConfidence = false;
    });
  }

  Future<void> _analyze() async {
    final image = _image;
    final token = context.read<AuthProvider>().token;
    if (image == null || token == null || _analyzing) {
      return;
    }

    final allowed = await ensureStandardAccess(context);
    if (!allowed || !mounted) {
      return;
    }

    setState(() => _analyzing = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;

    try {
      final json = await ApiService().analyzeColorAnalysis(
        token: token,
        imageFile: image,
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      final result = ColorAnalysisResult.fromJson(json);
      if (!result.isReliable) {
        setState(() {
          _result = null;
          _lowConfidence = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 120));
        if (_scrollController.hasClients) {
          await _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
          );
        }
        return;
      }
      setState(() {
        _result = result;
        _lowConfidence = false;
      });
      await context.read<ProfileProvider>().checkProfile(
            token,
            languageCode: languageCode,
          );
      await Future<void>.delayed(const Duration(milliseconds: 160));
      if (_scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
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
          SnackBar(content: Text(l10n.colorAnalysisError)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _analyzing = false);
      }
    }
  }

  Future<void> _shareCard() async {
    final result = _result;
    if (result == null || _sharing) {
      return;
    }
    final l10n = context.l10n;
    final isVip = context.read<ProfileProvider>().isVip;
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        return;
      }
      final bytes = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ciloria_color_${result.seasonBasic}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: ColorPaletteTemplates.shareCaption(
            l10n,
            undertone: result.undertone,
            seasonBasic: result.seasonBasic,
            seasonDetailed: result.seasonDetailed,
            preferDetailed: isVip && result.seasonDetailed.isNotEmpty,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.colorAnalysisError)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final result = _result;
    final isVip = context.watch<ProfileProvider>().isVip;

    return Scaffold(
      backgroundColor: SeraColors.cream,
      appBar: AppBar(
        title: Text(l10n.colorAnalysisScreenTitle),
        backgroundColor: SeraColors.cream,
      ),
      body: FeatureGateWidget(
        requiredTier: SubscriptionTier.standard,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            Text(
              l10n.colorAnalysisSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            AspectRatio(
              aspectRatio: 3 / 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SeraColors.radiusLg),
                child: _image == null
                    ? Container(
                        color: SeraColors.creamDark,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.palette_outlined,
                          size: 64,
                          color: SeraColors.primaryPink.withValues(alpha: 0.7),
                        ),
                      )
                    : Image.file(_image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _analyzing
                        ? null
                        : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(l10n.colorAnalysisPickCamera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _analyzing
                        ? null
                        : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.colorAnalysisPickGallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: (_image == null || _analyzing) ? null : _analyze,
              style: FilledButton.styleFrom(
                backgroundColor: SeraColors.blushPinkDeep,
                foregroundColor: SeraColors.onPrimary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _analyzing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : Text(l10n.colorAnalysisAnalyze),
            ),
            if (_lowConfidence) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SeraColors.warningAmberBg,
                  borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                  border: Border.all(color: SeraColors.warningAmberBorder),
                ),
                child: Text(
                  l10n.colorAnalysisLowConfidence,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.warningAmberText,
                    height: 1.45,
                  ),
                ),
              ),
            ],
            if (result != null) ...[
              const SizedBox(height: 24),
              // Retired color-analysis feature: no coin/bonus promises.
              if (result.firstTime) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: SeraColors.sageGreenLight,
                    borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                  ),
                  child: Text(
                    l10n.colorAnalysisCoinsBanner,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: SeraColors.darkSage,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              RepaintBoundary(
                key: _cardKey,
                child: _ColorShareCard(
                  result: result,
                  showDetailed: isVip && result.seasonDetailed.isNotEmpty,
                ),
              ),
              if (result.vipDetailsLocked) ...[
                const SizedBox(height: 14),
                _VipUpgradeInvite(
                  onUpgrade: () => openSubscriptionPaywall(context),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: _sharing ? null : _shareCard,
                icon: _sharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(l10n.colorAnalysisShareButton),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VipUpgradeInvite extends StatelessWidget {
  const _VipUpgradeInvite({required this.onUpgrade});

  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SeraColors.lightPink,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.primaryPink.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: SeraColors.blushPinkDeep,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.colorAnalysisVipLockedTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.textBody,
                    fontWeight: FontWeight.w700,
                  ),
                  softWrap: true,
                  maxLines: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.colorAnalysisVipLockedBody,
            style: theme.textTheme.bodySmall?.copyWith(
              color: SeraColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onUpgrade,
            style: FilledButton.styleFrom(
              backgroundColor: SeraColors.blushPinkDeep,
              foregroundColor: SeraColors.onPrimary,
              minimumSize: const Size.fromHeight(44),
            ),
            child: Text(l10n.featureLockedUpgradeCta),
          ),
        ],
      ),
    );
  }
}

class _ColorShareCard extends StatelessWidget {
  const _ColorShareCard({
    required this.result,
    required this.showDetailed,
  });

  final ColorAnalysisResult result;
  final bool showDetailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final undertone =
        ColorPaletteTemplates.undertoneLabel(l10n, result.undertone);
    final seasonTitle = showDetailed
        ? ColorPaletteTemplates.seasonDetailedLabel(
            l10n,
            result.seasonDetailed,
          )
        : ColorPaletteTemplates.seasonBasicLabel(l10n, result.seasonBasic);
    final description = ColorPaletteTemplates.seasonDescription(
      l10n,
      seasonBasic: result.seasonBasic,
      seasonDetailed: result.seasonDetailed,
      preferDetailed: showDetailed,
    );
    final swatches = ColorPaletteTemplates.swatchesFor(
      seasonBasic: result.seasonBasic,
      seasonDetailed: result.seasonDetailed,
      preferDetailed: showDetailed,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            SeraColors.cream,
            Color(0xFFF6E4D8),
            SeraColors.lightPink,
          ],
        ),
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        border: Border.all(
          color: SeraColors.primaryPink.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.colorAnalysisBrandMark,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: SeraColors.blushPinkDeep,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              if (result.confidence > 0)
                Text(
                  '${result.confidence}%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: SeraColors.darkSage,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            seasonTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: SeraColors.textBody,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${l10n.colorAnalysisUndertoneHeading}: $undertone',
            style: theme.textTheme.titleSmall?.copyWith(
              color: SeraColors.darkSage,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: SeraColors.textBody,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.colorAnalysisPaletteHeading,
            style: theme.textTheme.labelLarge?.copyWith(
              color: SeraColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in swatches)
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
