import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../data/irritation_storage.dart';
import '../../data/routine_checklist_storage.dart';
import '../../l10n/app_localizations.dart';
import '../../models/irritation_models.dart';
import '../../models/scan_history_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../utils/irritation_helpers.dart';
import '../theme.dart';
import 'skin_comfort_prompt.dart';

enum RoutineChecklistSlot { morning, evening }

/// Checkable morning/evening routine steps with day-local state, optional
/// product linkage for irritation detective, and server completion flags.
class RoutineChecklistSection extends StatefulWidget {
  const RoutineChecklistSection({
    super.key,
    required this.slot,
    required this.title,
    required this.steps,
    required this.accent,
    this.shelfProducts = const [],
    this.scanHistory = const [],
  });

  final RoutineChecklistSlot slot;
  final String title;
  final List<String> steps;
  final Color accent;

  /// Owned / shelf product names (for step→product binding).
  final List<String> shelfProducts;

  /// Scan archive (INCI lookup by product label).
  final List<ScanHistoryItem> scanHistory;

  @override
  State<RoutineChecklistSection> createState() =>
      _RoutineChecklistSectionState();
}

class _RoutineChecklistSectionState extends State<RoutineChecklistSection> {
  List<bool> _checks = const [];
  bool _ready = false;
  bool _showCelebration = false;
  String get _slotKey =>
      widget.slot == RoutineChecklistSlot.morning ? 'morning' : 'evening';

  List<String> get _displaySteps {
    final steps = widget.steps
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != '—')
        .take(3)
        .toList();
    return steps;
  }

  ChecklistStepProduct? _productForStep(int index, String stepLabel) {
    return matchStepProduct(
      stepLabel: stepLabel,
      shelfProducts: widget.shelfProducts,
      scanHistory: widget.scanHistory,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void didUpdateWidget(covariant RoutineChecklistSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.steps.join('|') != widget.steps.join('|') ||
        oldWidget.slot != widget.slot) {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    final userId = auth.userId;
    final token = auth.token;
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final steps = _displaySteps;
    if (userId == null || steps.isEmpty) {
      if (mounted) {
        setState(() {
          _checks = const [];
          _ready = true;
          _showCelebration = false;
        });
      }
      return;
    }

    var checks = await RoutineChecklistStorage.readChecks(
      userId: userId,
      slot: _slotKey,
      stepCount: steps.length,
    );

    if (token != null) {
      try {
        final status = await ApiService().fetchRoutineDailyCompletion(
          token: token,
          languageCode: languageCode,
          date: RoutineChecklistStorage.todayKey(),
        );
        final serverDone = _slotKey == 'morning'
            ? status['morning_completed'] == true
            : status['evening_completed'] == true;
        if (serverDone && !checks.any((c) => c)) {
          checks = List<bool>.filled(steps.length, true);
          await RoutineChecklistStorage.saveChecks(
            userId: userId,
            slot: _slotKey,
            checks: checks,
          );
        }
      } catch (_) {
        // Offline / API soft-fail: keep local checks.
      }
    }

    final celebrated = await RoutineChecklistStorage.wasCelebrated(
      userId: userId,
      slot: _slotKey,
    );
    final allDone = checks.isNotEmpty && checks.every((c) => c);

    if (!mounted) {
      return;
    }
    setState(() {
      _checks = checks;
      _ready = true;
      _showCelebration = allDone;
      if (allDone && !celebrated) {
        _showCelebration = true;
      }
    });
  }

  Future<void> _toggle(int index) async {
    final auth = context.read<AuthProvider>();
    final irritation = context.read<IrritationProvider>();
    final userId = auth.userId;
    final token = auth.token;
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    if (userId == null || !_ready || index < 0 || index >= _checks.length) {
      return;
    }

    final steps = _displaySteps;
    final wasComplete = _checks.every((c) => c);
    final next = List<bool>.from(_checks);
    final checkingOn = !next[index];
    next[index] = checkingOn;
    final nowComplete = next.every((c) => c);

    setState(() => _checks = next);
    await RoutineChecklistStorage.saveChecks(
      userId: userId,
      slot: _slotKey,
      checks: next,
    );

    if (checkingOn && index < steps.length) {
      final label = steps[index];
      final product = _productForStep(index, label);
      await irritation.logChecklistProductUse(
        slot: _slotKey,
        stepIndex: index,
        stepLabel: label,
        product: product,
        shelfProducts: widget.shelfProducts,
        scanHistory: widget.scanHistory,
      );
    }

    if (token != null && wasComplete != nowComplete) {
      try {
        final resp = await ApiService().upsertRoutineDailyCompletion(
          token: token,
          slot: _slotKey,
          completed: nowComplete,
          languageCode: languageCode,
          date: RoutineChecklistStorage.todayKey(),
          utcOffsetMinutes: DateTime.now().timeZoneOffset.inMinutes,
        );
        if (nowComplete && mounted) {
          final pointsJson = resp['points'];
          if (pointsJson is Map<String, dynamic>) {
            context.read<PointsProvider>().handleRoutinePoints(pointsJson);
          } else if (pointsJson is Map) {
            context.read<PointsProvider>().handleRoutinePoints(
                  Map<String, dynamic>.from(pointsJson),
                );
          }
        }
      } catch (_) {
        // Keep local UI; server sync can retry next toggle/load.
      }
    }

    if (nowComplete && !wasComplete) {
      final already = await RoutineChecklistStorage.wasCelebrated(
        userId: userId,
        slot: _slotKey,
      );
      if (!already) {
        await RoutineChecklistStorage.markCelebrated(
          userId: userId,
          slot: _slotKey,
        );
        if (!mounted) {
          return;
        }
        setState(() => _showCelebration = true);
      } else if (mounted) {
        setState(() => _showCelebration = true);
      }
      await _maybeAskComfort(userId, irritation);
    } else if (!nowComplete && mounted) {
      setState(() => _showCelebration = false);
    }
  }

  Future<void> _maybeAskComfort(
    String userId,
    IrritationProvider irritation,
  ) async {
    final prompted = await IrritationStorage.wasComfortPrompted(
      userId: userId,
      slot: _slotKey,
    );
    if (prompted || !mounted) {
      return;
    }
    await IrritationStorage.markComfortPrompted(
      userId: userId,
      slot: _slotKey,
    );
    if (!mounted) {
      return;
    }
    final irritated = await showSkinComfortPrompt(context);
    if (!mounted || irritated == null) {
      return;
    }
    await irritation.recordComfort(
      slot: _slotKey,
      irritated: irritated,
    );
    if (!mounted) {
      return;
    }
    await showComfortAck(context, irritated: irritated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final steps = _displaySteps;

    if (steps.isEmpty) {
      return const SizedBox.shrink();
    }

    final checks = _ready && _checks.length == steps.length
        ? _checks
        : List<bool>.filled(steps.length, false);

    return Container(
      decoration: BoxDecoration(
        color: SeraColors.creamDark,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd + 4),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(SeraColors.spacingMd),
            decoration: BoxDecoration(
              color: widget.accent.withValues(alpha: 0.55),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(SeraColors.radiusMd + 4),
              ),
            ),
            child: Text(
              widget.title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(SeraColors.spacingMd),
            child: Column(
              children: [
                for (var index = 0; index < steps.length; index++) ...[
                  InkWell(
                    onTap: () => _toggle(index),
                    borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Visual ~28px (compact + shrinkWrap paint); hit
                          // target forced to 48×48 so adjacent rows don't
                          // rely on overlapping Material defaults.
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Checkbox(
                                value: checks[index],
                                onChanged: (_) => _toggle(index),
                                activeColor: SeraColors.sageGreenDeep,
                                checkColor: Colors.white,
                                side: BorderSide(
                                  color: SeraColors.blushPinkDeep
                                      .withValues(alpha: 0.7),
                                  width: 1.6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ),
                          const SizedBox(width: SeraColors.spacingSm),
                          Expanded(
                            child: Text(
                              steps[index],
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.35,
                                decoration: checks[index]
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: checks[index]
                                    ? SeraColors.textSecondary
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (index < steps.length - 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Icon(
                        Icons.arrow_downward_rounded,
                        size: 18,
                        color: colorScheme.primary.withValues(alpha: 0.35),
                      ),
                    ),
                ],
                if (_showCelebration) ...[
                  const SizedBox(height: SeraColors.spacingMd),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.celebration_rounded,
                        size: 32,
                        color: SeraColors.sageGreenDeep,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.slot == RoutineChecklistSlot.morning
                              ? l10n.routineMorningCompleteMessage
                              : l10n.routineEveningCompleteMessage,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SeraColors.sageGreenDeep,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
