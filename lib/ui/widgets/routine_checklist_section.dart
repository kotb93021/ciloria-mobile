import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/notification_service.dart';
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
import '../../utils/routine_windows.dart';
import '../theme.dart';
import 'golden_routine_check.dart';
import 'skin_comfort_prompt.dart';

enum RoutineChecklistSlot { morning, evening }

/// Checkable morning/evening routine steps keyed by [windowKey] (derived
/// from reminder times). Inactive windows show unchecked + "starts at".
class RoutineChecklistSection extends StatefulWidget {
  const RoutineChecklistSection({
    super.key,
    required this.slot,
    required this.title,
    required this.steps,
    required this.accent,
    this.shelfProducts = const [],
    this.scanHistory = const [],
    this.now,
    this.morningStart,
    this.eveningStart,
    this.onJumpToOther,
  });

  final RoutineChecklistSlot slot;
  final String title;
  final List<String> steps;
  final Color accent;
  final List<String> shelfProducts;
  final List<ScanHistoryItem> scanHistory;

  /// Injectable clock for tests (device local).
  final DateTime Function()? now;

  /// Optional overrides (tests / parent). Otherwise loaded from reminders.
  final TimeOfDay? morningStart;
  final TimeOfDay? eveningStart;

  /// SnackBar action: scroll / focus the currently active section.
  final VoidCallback? onJumpToOther;

  @override
  State<RoutineChecklistSection> createState() =>
      _RoutineChecklistSectionState();
}

class _RoutineChecklistSectionState extends State<RoutineChecklistSection>
    with WidgetsBindingObserver {
  List<bool> _checks = const [];
  bool _ready = false;
  bool _showCelebration = false;
  bool _active = true;
  String _windowKey = '';
  String _dateKey = '';
  TimeOfDay _morning = kDefaultMorningStart;
  TimeOfDay _evening = kDefaultEveningStart;
  DateTime? _nextStartsAt;
  Timer? _boundaryTimer;

  DateTime _now() => (widget.now ?? DateTime.now)();

  RoutineWindowSlot get _windowSlot =>
      widget.slot == RoutineChecklistSlot.morning
          ? RoutineWindowSlot.morning
          : RoutineWindowSlot.evening;

  String get _apiSlot =>
      widget.slot == RoutineChecklistSlot.morning ? 'morning' : 'evening';

  List<String> get _displaySteps {
    return widget.steps
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != '—')
        .take(3)
        .toList();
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
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _boundaryTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _bootstrap();
    }
  }

  @override
  void didUpdateWidget(covariant RoutineChecklistSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final stepsChanged = oldWidget.steps.join('|') != widget.steps.join('|');
    final slotChanged = oldWidget.slot != widget.slot;
    final timesChanged = oldWidget.morningStart != widget.morningStart ||
        oldWidget.eveningStart != widget.eveningStart;
    if (stepsChanged || slotChanged || timesChanged) {
      _bootstrap();
    }
  }

  Future<void> _loadTimes() async {
    if (widget.morningStart != null && widget.eveningStart != null) {
      final resolved = resolveRoutineTimes(
        morning: widget.morningStart,
        evening: widget.eveningStart,
      );
      _morning = resolved.$1;
      _evening = resolved.$2;
      return;
    }
    final service = NotificationService.instance;
    final m = await service.getMorningTime();
    final e = await service.getEveningTime();
    final resolved = resolveRoutineTimes(morning: m, evening: e);
    _morning = resolved.$1;
    _evening = resolved.$2;
  }

  void _armBoundaryTimer() {
    _boundaryTimer?.cancel();
    final boundary = nextBoundary(
      _now(),
      morningStart: _morning,
      eveningStart: _evening,
    );
    var delay = boundary.difference(_now());
    if (delay.isNegative) {
      delay = Duration.zero;
    }
    // Tiny buffer so we land after the boundary.
    delay += const Duration(milliseconds: 50);
    _boundaryTimer = Timer(delay, () {
      if (!mounted) {
        return;
      }
      _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    await _loadTimes();
    if (!mounted) {
      return;
    }
    final now = _now();
    final active = currentWindow(
      now,
      morningStart: _morning,
      eveningStart: _evening,
    );
    final isActive = active.slot == _windowSlot;
    final slotWindow = isActive
        ? active
        : windowForSlot(
            now,
            _windowSlot,
            morningStart: _morning,
            eveningStart: _evening,
          );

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
          _active = isActive;
          _windowKey = slotWindow.windowKey;
          _dateKey = slotWindow.dateKey;
          _nextStartsAt = isActive ? null : slotWindow.start;
        });
        _armBoundaryTimer();
      }
      return;
    }

    List<bool> checks;
    if (!isActive) {
      // Inactive window always shows unchecked (derived reset).
      checks = List<bool>.filled(steps.length, false);
    } else {
      checks = await RoutineChecklistStorage.readChecks(
        userId: userId,
        windowKey: active.windowKey,
        stepCount: steps.length,
      );

      if (token != null) {
        try {
          final status = await ApiService().fetchRoutineDailyCompletion(
            token: token,
            languageCode: languageCode,
            date: active.dateKey,
          );
          final serverDone = _apiSlot == 'morning'
              ? status['morning_completed'] == true
              : status['evening_completed'] == true;
          if (serverDone && !checks.any((c) => c)) {
            checks = List<bool>.filled(steps.length, true);
            await RoutineChecklistStorage.saveChecks(
              userId: userId,
              windowKey: active.windowKey,
              checks: checks,
            );
          }
        } catch (_) {
          // Offline / API soft-fail: keep local checks.
        }
      }
    }

    final celebrated = isActive
        ? await RoutineChecklistStorage.wasCelebrated(
            userId: userId,
            windowKey: active.windowKey,
          )
        : false;
    final allDone = isActive && checks.isNotEmpty && checks.every((c) => c);

    if (!mounted) {
      return;
    }
    setState(() {
      _checks = checks;
      _ready = true;
      _showCelebration = allDone;
      _active = isActive;
      _windowKey = (isActive ? active : slotWindow).windowKey;
      _dateKey = (isActive ? active : slotWindow).dateKey;
      _nextStartsAt = isActive ? null : slotWindow.start;
      if (allDone && !celebrated) {
        _showCelebration = true;
      }
    });
    _armBoundaryTimer();
  }

  String _formatStartsAt(BuildContext context) {
    final at = _nextStartsAt;
    if (at == null) {
      return '';
    }
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: at.hour, minute: at.minute),
    );
  }

  void _onInactiveTap() {
    final l10n = context.l10n;
    final time = _formatStartsAt(context);
    final isMorning = widget.slot == RoutineChecklistSlot.morning;
    final message = isMorning
        ? l10n.routineMorningInactiveSnack(time)
        : l10n.routineEveningInactiveSnack(time);
    final actionLabel =
        isMorning ? l10n.routineJumpToEvening : l10n.routineJumpToMorning;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: widget.onJumpToOther == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                onPressed: widget.onJumpToOther!,
              ),
      ),
    );
  }

  Future<void> _toggle(int index) async {
    if (!_active) {
      _onInactiveTap();
      return;
    }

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
      windowKey: _windowKey,
      checks: next,
    );

    if (checkingOn && index < steps.length) {
      final label = steps[index];
      final product = _productForStep(index, label);
      await irritation.logChecklistProductUse(
        slot: _apiSlot,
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
          slot: _apiSlot,
          completed: nowComplete,
          languageCode: languageCode,
          date: _dateKey,
          utcOffsetMinutes: _now().timeZoneOffset.inMinutes,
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
        windowKey: _windowKey,
      );
      if (!already) {
        await RoutineChecklistStorage.markCelebrated(
          userId: userId,
          windowKey: _windowKey,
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
    // Gate on routine-window date (not DateTime.now calendar day) so an
    // evening after midnight does not prompt twice for the same routine day.
    final windowDateKey = _dateKey;
    if (windowDateKey.isEmpty) {
      return;
    }
    final prompted = await IrritationStorage.wasComfortPrompted(
      userId: userId,
      slot: _apiSlot,
      windowDateKey: windowDateKey,
    );
    if (prompted || !mounted) {
      return;
    }
    await IrritationStorage.markComfortPrompted(
      userId: userId,
      slot: _apiSlot,
      windowDateKey: windowDateKey,
    );
    if (!mounted) {
      return;
    }
    final irritated = await showSkinComfortPrompt(context);
    if (!mounted || irritated == null) {
      return;
    }
    await irritation.recordComfort(
      slot: _apiSlot,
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

    final opacity = _active ? 1.0 : 0.55;
    final headerGold = _showCelebration && _active;

    return Opacity(
      opacity: opacity,
      child: Container(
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
                border: headerGold
                    ? const Border(
                        bottom: BorderSide(
                          color: SeraColors.ciloriaGold,
                          width: 2,
                        ),
                      )
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: headerGold
                          ? SeraColors.ciloriaGold
                          : colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!_active && _nextStartsAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.routineWindowStartsAt(_formatStartsAt(context)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                  ],
                ],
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
                            GoldenRoutineCheck(
                              value: checks[index],
                              enabled: _active,
                              semanticLabel: checks[index]
                                  ? l10n.semanticsRoutineStepChecked
                                  : l10n.semanticsRoutineStepUnchecked,
                              onChanged: (_) => _toggle(index),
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
                  if (_showCelebration && _active) ...[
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
      ),
    );
  }
}
