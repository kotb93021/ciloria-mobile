import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/skin_type_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../utils/feature_gate.dart';
import '../theme.dart';
import '../widgets/ciloria_live_face_scan.dart';
import 'skin_type_result_screen.dart';

class SkinTypeScanScreen extends StatefulWidget {
  const SkinTypeScanScreen({super.key});

  @override
  State<SkinTypeScanScreen> createState() => _SkinTypeScanScreenState();
}

class _SkinTypeScanScreenState extends State<SkinTypeScanScreen> {
  int _liveSession = 0;
  bool _analyzing = false;
  String? _error;
  bool _lowConfidence = false;

  Future<void> _onCaptured(File image) async {
    if (_analyzing) {
      return;
    }
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }

    setState(() {
      _analyzing = true;
      _error = null;
      _lowConfidence = false;
    });

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final l10n = context.l10n;

    try {
      final json = await ApiService().analyzeSkinType(
        token: token,
        imageFile: image,
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      final result = SkinTypeResult.fromJson(json);
      if (!result.isReliable) {
        setState(() {
          _analyzing = false;
          _lowConfidence = true;
          _liveSession += 1;
        });
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SkinTypeResultScreen(result: result),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (isFeatureLockError(error)) {
        await handleFeatureLockError(context, error);
        if (mounted) {
          setState(() {
            _analyzing = false;
            _liveSession += 1;
          });
        }
        return;
      }
      setState(() {
        _analyzing = false;
        _error = error.message;
        _liveSession += 1;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _analyzing = false;
        _error = l10n.skinTypeScanError;
        _liveSession += 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.skinTypeScanTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingLg,
            SeraColors.spacingSm,
            SeraColors.spacingLg,
            SeraColors.spacingLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.skinTypeScanSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: SeraColors.spacingMd),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(SeraColors.radiusLg),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CiloriaLiveFaceScan(
                            key: ValueKey<int>(_liveSession),
                            enabled: !_analyzing,
                            onCaptured: _onCaptured,
                          ),
                          if (_analyzing)
                            ColoredBox(
                              color: Colors.black.withValues(alpha: 0.45),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const CircularProgressIndicator(
                                      color: SeraColors.blushPinkDeep,
                                    ),
                                    const SizedBox(height: SeraColors.spacingMd),
                                    Text(
                                      l10n.skinTypeScanAnalyzing,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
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
                ),
              ),
              if (_lowConfidence) ...[
                const SizedBox(height: SeraColors.spacingMd),
                Text(
                  l10n.skinTypeScanLowConfidence,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SeraColors.blushPinkDeep,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: SeraColors.spacingMd),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
