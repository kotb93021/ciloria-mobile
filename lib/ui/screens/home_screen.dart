import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/routine_storage.dart';
import '../../models/routine.dart';
import '../../models/routine_source.dart';

import '../../core/services/notification_service.dart';
import '../../data/api_service.dart';
import '../../data/weather_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/avatar_provider.dart';

import '../../providers/profile_provider.dart';

import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/routine_safety_provider.dart';
import '../../providers/scan_history_provider.dart';

import 'my_points_screen.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/feature_gate.dart';
import '../../utils/cycle_timeline.dart';
import '../../utils/local_calendar.dart';
import '../theme.dart';
import '../widgets/cycle_timeline_card.dart';
import '../widgets/cycle_routine_banner.dart';
import '../widgets/daily_tip_card.dart';
import '../widgets/home_showcase_overlay.dart';
import '../widgets/irritation_notice_card.dart';
import '../widgets/routine_checklist_section.dart';
import '../widgets/chat_entry_button.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/care_course_home_card.dart';
import '../widgets/sensitivity_new_choice_card.dart';
import '../../models/chat_context.dart';
import '../../models/chat_models.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/treatment_course_provider.dart';
import '../../utils/chat_context_builders.dart';
import 'chat_screen.dart';
import 'face_scan_screen.dart';
import 'profile_screen.dart';
import 'owned_products_routine_screen.dart';
import 'scan_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  String? _dailyTip;
  String? _tipLanguageCode;
  bool _tipOutdated = false;
  Timer? _midnightTipTimer;
  List<WeatherDayOutlook> _weatherWeek = const [];
  final _scanKey = GlobalKey();
  final _faceKey = GlobalKey();
  final _profileKey = GlobalKey();
  final _routineKey = GlobalKey();
  final _morningChecklistKey = GlobalKey();
  final _eveningChecklistKey = GlobalKey();
  bool _cycleBannerVisible = true;
  String? _cycleBannerPhaseKey;
  bool _productsTabRequested = false;

  void _jumpToChecklist(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) {
      return;
    }
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0.12,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRoutine();
      _loadDailyTip();
      _loadTreatmentCourse();
      _loadIrritationContext();
      _maybeShowShowcase();
      _syncCycleBannerVisibility();
      _wirePointsFeedback();
      _ensurePointsBootstrap();
    });
  }

  @override
  void dispose() {
    _midnightTipTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleMidnightTipRefresh() {
    _midnightTipTimer?.cancel();
    final wait = LocalCalendar.durationUntilNextLocalMidnight();
    _midnightTipTimer = Timer(wait + const Duration(seconds: 1), () {
      if (!mounted) return;
      _loadDailyTip(forceNetwork: true);
      _scheduleMidnightTipRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<PointsProvider>().onAppResumed();
      // PROMPT 41A — refetch tip when local calendar date may have rolled.
      _loadDailyTip();
      _scheduleMidnightTipRefresh();
    }
  }

  void _wirePointsFeedback() {
    final points = context.read<PointsProvider>();
    points.onEarnFeedback = (pts, label, {bool isStreakMilestone = false}) {
      if (!mounted) return;
      final reduce = MediaQuery.disableAnimationsOf(context);
      final l10n = context.l10n;
      final resolvedLabel = switch (label) {
        'routine' => l10n.pointsRoutineLabel,
        'points' => l10n.pointsGenericLabel,
        _ => label,
      };
      final text = isStreakMilestone
          ? l10n.pointsStreakMilestoneSnack(points.streakCurrent)
          : l10n.pointsEarnSnack(pts, resolvedLabel);
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Semantics(
            liveRegion: true,
            child: Text(text),
          ),
          behavior: SnackBarBehavior.floating,
          duration: reduce
              ? const Duration(milliseconds: 1200)
              : const Duration(milliseconds: 2200),
        ),
      );
    };
  }

  Future<void> _ensurePointsBootstrap() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final uid = auth.userId;
    if (token == null || uid == null) return;
    final points = context.read<PointsProvider>();
    if (!points.isAvailable && points.balance == null) {
      final languageCode =
          context.read<LanguageProvider>().locale.languageCode;
      await points.bootstrap(
        token: token,
        userId: uid,
        languageCode: languageCode,
      );
    }
  }

  Future<void> _loadIrritationContext() async {
    if (!mounted) {
      return;
    }
    final auth = context.read<AuthProvider>();
    final userId = auth.userId;
    final token = auth.token;
    final irritation = context.read<IrritationProvider>();
    final safety = context.read<RoutineSafetyProvider>();
    await irritation.load(userId);
    await safety.bindUser(userId);
    if (token != null && mounted) {
      final languageCode =
          context.read<LanguageProvider>().locale.languageCode;
      final history = context.read<ScanHistoryProvider>();
      // Irritation matching only needs recent scans (server-side 120d window).
      await history.loadHistory(
        token: token,
        languageCode: languageCode,
        limit: 50,
        days: 120,
      );
      if (!mounted) {
        return;
      }
      final routine = context.read<RoutineProvider>();
      final profile = context.read<ProfileProvider>();
      final r = routine.routine;
      await safety.syncMapsAndTips(
        token: token,
        morningSteps: r?.morningStepsBrief ?? const [],
        eveningSteps: r?.nightStepsBrief ?? const [],
        shelfProducts: routine.productsList,
        scanHistory: history.items,
        languageCode: languageCode,
        isVipClientHint: profile.isVip,
      );
    }
  }

  Future<void> _syncCycleBannerVisibility() async {
    final userId = context.read<AuthProvider>().userId;
    final profile = context.read<ProfileProvider>().profile;
    final routine = context.read<RoutineProvider>().routine;
    if (userId == null) {
      return;
    }
    final phaseKey = (routine?.cyclePhase.isNotEmpty == true &&
            routine!.cyclePhase != 'normal')
        ? routine.cyclePhase
        : RoutineStorage.resolveCyclePhaseKey(profile);
    final dismissed =
        await RoutineStorage.readDismissedCycleBannerPhase(userId);
    if (!mounted) {
      return;
    }
    setState(() {
      _cycleBannerPhaseKey = phaseKey;
      _cycleBannerVisible = dismissed != phaseKey;
    });
  }

  Future<void> _dismissCycleBanner(String phaseKey) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId != null) {
      await RoutineStorage.saveDismissedCycleBannerPhase(userId, phaseKey);
    }
    if (!mounted) {
      return;
    }
    setState(() => _cycleBannerVisible = false);
  }

  Future<void> _restoreCycleBanner(String phaseKey) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId != null) {
      await RoutineStorage.clearDismissedCycleBannerPhase(userId);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _cycleBannerPhaseKey = phaseKey;
      _cycleBannerVisible = true;
    });
  }

  Future<void> _loadTreatmentCourse() async {
    if (!mounted) {
      return;
    }
    final auth = context.read<AuthProvider>();
    final userId = auth.userId;
    await context.read<TreatmentCourseProvider>().load(userId);
    if (!mounted) return;
    await context.read<CareCourseProvider>().load(
          userId,
          token: auth.token,
          languageCode: context.read<LanguageProvider>().locale.languageCode,
          countryCode: auth.countryCode,
        );
  }

  Future<void> _maybeShowShowcase() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) {
      return;
    }
    final l10n = context.l10n;
    await HomeShowcaseOverlay.show(
      context: context,
      steps: [
        ShowcaseStep(
          key: _scanKey,
          title: l10n.showcaseScanTitle,
          body: l10n.showcaseScanBody,
        ),
        ShowcaseStep(
          key: _faceKey,
          title: l10n.showcaseFaceTitle,
          body: l10n.showcaseFaceBody,
        ),
        ShowcaseStep(
          title: l10n.showcaseRoutineTitle,
          body: l10n.showcaseRoutineBody,
        ),
        ShowcaseStep(title: l10n.showcaseTipTitle, body: l10n.showcaseTipBody),
        ShowcaseStep(
          title: l10n.showcaseShelfTitle,
          body: l10n.showcaseShelfBody,
        ),
        ShowcaseStep(
          title: l10n.showcaseConflictTitle,
          body: l10n.showcaseConflictBody,
        ),
        ShowcaseStep(
          key: _profileKey,
          title: l10n.showcaseProfileTitle,
          body: l10n.showcaseProfileBody,
        ),
        ShowcaseStep(
          title: l10n.showcasePlansTitle,
          body: l10n.showcasePlansBody,
        ),
      ],
    );
  }

  void _syncTipLanguageIfNeeded(String languageCode) {
    if (_tipLanguageCode == languageCode) {
      return;
    }
    _tipLanguageCode = languageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      final userId = context.read<AuthProvider>().userId;
      if (userId == null) {
        return;
      }
      final cached = await RoutineStorage.readDailyTipForToday(
        userId,
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      if (cached != null && cached.trim().isNotEmpty) {
        setState(() => _dailyTip = cached);
      } else {
        setState(() => _dailyTip = null);
        await _loadDailyTip();
      }
    });
  }

  Future<void> _loadDailyTip({bool forceNetwork = false}) async {
    final authProvider = context.read<AuthProvider>();

    final token = authProvider.token;
    final userId = authProvider.userId;

    if (token == null || userId == null) {
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    _scheduleMidnightTipRefresh();

    // Week strip always refreshes from Open-Meteo (independent of tip cache).
    WeatherSnapshot? weather;
    try {
      weather = await WeatherService().fetchForCountry(
        authProvider.countryCode,
      );
      if (mounted && weather != null && weather.week.isNotEmpty) {
        setState(() => _weatherWeek = weather!.week);
      }
    } catch (_) {
      // Optional enrichment — tip still loads without week icons.
    }

    if (!forceNetwork) {
      final cached = await RoutineStorage.readDailyTipForToday(
        userId,
        languageCode: languageCode,
      );
      if (cached != null && cached.trim().isNotEmpty) {
        if (mounted) {
          setState(() {
            _dailyTip = cached;
            _tipOutdated = false;
          });
        }
        await NotificationService.instance.updateDailyTipBody(
          tip: cached,
          languageCode: languageCode,
          countryCode: authProvider.countryCode,
        );
        return;
      }
    }

    try {
      weather ??= await WeatherService().fetchForCountry(
        authProvider.countryCode,
      );
      final localDate = LocalCalendar.dateKey();
      final tip = await ApiService().getTodayInsight(
        token: token,
        languageCode: languageCode,
        temperature: weather?.temperature,
        humidity: weather?.humidity,
        uvIndex: weather?.uvIndex,
        weatherCondition: weather?.condition,
        localDate: localDate,
        tzOffsetMinutes: LocalCalendar.tzOffsetMinutes(),
      );

      await RoutineStorage.saveDailyTip(
        userId,
        tip,
        languageCode: languageCode,
        localDate: localDate,
      );
      await NotificationService.instance.updateDailyTipBody(
        tip: tip,
        languageCode: languageCode,
        countryCode: authProvider.countryCode,
      );

      if (mounted) {
        setState(() {
          _dailyTip = tip;
          _tipOutdated = false;
          if (weather != null && weather.week.isNotEmpty) {
            _weatherWeek = weather.week;
          }
        });
      }
    } catch (_) {
      // Offline / API down — keep yesterday's tip with an outdated hint.
      final stale = await RoutineStorage.readStaleDailyTip(
        userId,
        languageCode: languageCode,
      );
      if (stale != null && mounted) {
        setState(() {
          _dailyTip = stale.tip;
          _tipOutdated = true;
        });
      }
    }
  }

  Future<void> _loadRoutine({bool force = false}) async {
    final authProvider = context.read<AuthProvider>();

    final profileProvider = context.read<ProfileProvider>();

    final routineProvider = context.read<RoutineProvider>();

    final token = authProvider.token;
    final userId = authProvider.userId;

    if (token == null || userId == null || routineProvider.isLoading) {
      return;
    }

    if (!force &&
        routineProvider.hasLoaded &&
        routineProvider.routine != null &&
        routineProvider.errorMessage == null) {
      await _syncCycleBannerVisibility();
      return;
    }

    if (force) {
      routineProvider.clearError();
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;

    await routineProvider.ensureHomeRoutine(
      userId: userId,

      token: token,

      profile: profileProvider.profile,

      languageCode: languageCode,
    );
    await _syncCycleBannerVisibility();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ciloria = context.sera;
    final l10n = context.l10n;
    final languageCode = context.watch<LanguageProvider>().locale.languageCode;
    _syncTipLanguageIfNeeded(languageCode);
    final profileProvider = context.watch<ProfileProvider>();
    final routineProvider = context.watch<RoutineProvider>();
    final auth = context.watch<AuthProvider>();

    final tipText = (_dailyTip ?? routineProvider.routine?.expertAdvice ?? '')
        .trim();
    final scanHistory =
        context.watch<ScanHistoryProvider>().itemsWithinDays(120);
    final irritation = context.watch<IrritationProvider>();
    final shelfProducts = routineProvider.productsList;

    final showVerifyBanner = auth.isAuthenticated && !auth.emailVerified;

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            HomeQuickActionsBar(
              scanKey: _scanKey,
              faceKey: _faceKey,
              profileKey: _profileKey,
              onScan: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ScanScreen(),
                  ),
                );
                if (!context.mounted) return;
                await reloadScanHistoryAfterScan(context);
              },
              onFaceScan: () async {
                final allowed = await ensureStandardAccess(context);
                if (!allowed || !context.mounted) {
                  return;
                }
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FaceScanScreen(),
                  ),
                );
              },
              onChat: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChatScreen(
                      source: ChatSource.home,
                      chatContext: ChatContext.none,
                    ),
                  ),
                );
              },
              onProfile: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
            ),
            if (showVerifyBanner)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SeraColors.spacingMd,
                  0,
                  SeraColors.spacingMd,
                  SeraColors.spacingSm,
                ),
                child: _EmailVerifyBanner(
                  onResend: () async {
                    final email = auth.email;
                    if (email == null) {
                      return;
                    }
                    final message = await auth.resendVerification(
                      email: email,
                      languageCode: languageCode,
                    );
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          message ??
                              auth.errorMessage ??
                              l10n.resendVerificationSent,
                        ),
                      ),
                    );
                  },
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: colorScheme.secondary,
                onRefresh: () async {
                  await _loadDailyTip();
                  await auth.refreshEmailVerificationStatus(
                    languageCode: languageCode,
                  );
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHeader(theme, colorScheme, ciloria, l10n, auth),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: SeraColors.spacingSm),
                    ),
                    SliverToBoxAdapter(
                      child: CycleTimelineCard(
                        profile: profileProvider.profile,
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: SeraColors.spacingSm + 4),
                    ),
                    const SliverToBoxAdapter(child: CareCourseHomeCard()),
                    const SliverToBoxAdapter(
                      child: SensitivityNewChoiceCard(),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          SeraColors.spacingMd,
                          SeraColors.spacingSm,
                          SeraColors.spacingMd,
                          0,
                        ),
                        child: OutlinedButton.icon(
                          key: const Key('home_owned_products_cta'),
                          onPressed: _openOwnedProductsBuilder,
                          icon: const Icon(Icons.inventory_2_outlined),
                          label: Text(l10n.homeOwnedProductsButton),
                        ),
                      ),
                    ),
                    if (routineProvider.isLoading &&
                        routineProvider.routine == null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildLoadingState(
                          theme,
                          colorScheme,
                          ciloria,
                          l10n,
                        ),
                      )
                    else if (routineProvider.routine != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          SeraColors.spacingMd,
                          SeraColors.spacingMd,
                          SeraColors.spacingMd,
                          112,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            KeyedSubtree(
                              key: _routineKey,
                              child: _buildRoutineSourceSwitcher(
                                context,
                                l10n,
                                routineProvider,
                              ),
                            ),
                            const SizedBox(height: SeraColors.spacingSm),
                            _buildCycleRoutineHeader(
                              context,
                              l10n,
                              profileProvider.profile,
                              routineProvider.routine!,
                            ),
                            if (_showsRoutineUpdatesNote(
                              routineProvider.routine!,
                            )) ...[
                              const SizedBox(height: SeraColors.spacingSm),
                              Text(
                                l10n.routineUpdatesNote,
                                key: const Key('home_routine_updates_note'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SeraColors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: SeraColors.spacingLg),
                            if (_productsTabIsEmpty(routineProvider))
                              _buildProductsRoutineEmptyCard(theme, l10n)
                            else ...[
                            RoutineChecklistSection(
                              key: _morningChecklistKey,
                              slot: RoutineChecklistSlot.morning,
                              title: l10n.homeMorningSection,
                              steps: routineProvider.routine!.morningStepsBrief,
                              accent: ciloria.morningAccent,
                              shelfProducts: shelfProducts,
                              scanHistory: scanHistory,
                              onJumpToOther: () =>
                                  _jumpToChecklist(_eveningChecklistKey),
                            ),
                            const SizedBox(height: SeraColors.spacingLg),
                            RoutineChecklistSection(
                              key: _eveningChecklistKey,
                              slot: RoutineChecklistSlot.evening,
                              title: l10n.homeEveningSection,
                              steps: routineProvider.routine!.nightStepsBrief,
                              accent: ciloria.nightAccent,
                              shelfProducts: shelfProducts,
                              scanHistory: scanHistory,
                              onJumpToOther: () =>
                                  _jumpToChecklist(_morningChecklistKey),
                            ),
                            ],
                            if (irritation.topFinding != null) ...[
                              const SizedBox(height: SeraColors.spacingMd),
                              IrritationNoticeCard(
                                finding: irritation.topFinding!,
                              ),
                            ],
                            if (tipText.isNotEmpty) ...[
                              const SizedBox(height: SeraColors.spacingMd),
                              DailyTipCard(
                                tip: tipText,
                                week: _weatherWeek,
                                isOutdated: _tipOutdated,
                              ),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: ChatEntryButton(
                                  source: ChatSource.dailyTip,
                                  chatContext: buildDailyTipChatContext(
                                    tipText: tipText,
                                  ),
                                  onOpenContextSource: () async {
                                    if (!context.mounted) return false;
                                    Navigator.of(context).pop();
                                    return true;
                                  },
                                  label: l10n.chatAskAboutTip,
                                  compact: true,
                                ),
                              ),
                            ],
                          ]),
                        ),
                      )
                    else if (routineProvider.errorMessage != null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildErrorState(
                          theme,
                          colorScheme,
                          l10n,
                          routineProvider.errorMessage!,
                        ),
                      )
                    else
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyRoutineState(
                          theme,
                          colorScheme,
                          l10n,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    ThemeData theme,
    ColorScheme colorScheme,
    SeraThemeExtension ciloria,
    AppLocalizations l10n,
    AuthProvider authProvider,
  ) {
    final points = context.watch<PointsProvider>();
    final showChip = points.isAvailable && points.balance != null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        SeraColors.spacingMd,
        SeraColors.spacingSm,
        SeraColors.spacingMd,
        SeraColors.spacingSm + 2,
      ),
      padding: const EdgeInsets.all(SeraColors.spacingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer,
            ciloria.cardFill,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _HomeGreetingAvatar(
                name: authProvider.displayFirstName,
                vip: context.watch<ProfileProvider>().isVip,
              ),
              const SizedBox(width: SeraColors.spacingSm + 2),
              Expanded(
                child: Text(
                  l10n.homeGreetingNamed(authProvider.displayFirstName),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.start,
                ),
              ),
            ],
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            l10n.homeSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.start,
          ),
          if (showChip) ...[
            const SizedBox(height: SeraColors.spacingSm),
            _PointsChip(
              spendable: points.spendable,
              streak: points.streakCurrent,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MyPointsScreen(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingState(
    ThemeData theme,
    ColorScheme colorScheme,
    SeraThemeExtension ciloria,
    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingMd),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          const CircularProgressIndicator(color: SeraColors.blushPinkDeep),

          const SizedBox(height: SeraColors.spacingMd),

          Text(
            l10n.homeLoading,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
            ),
            textAlign: TextAlign.start,
          ),

          const SizedBox(height: SeraColors.spacingLg),

          _buildSkeletonCard(ciloria),

          const SizedBox(height: SeraColors.spacingSm + 2),

          _buildSkeletonCard(ciloria),
        ],
      ),
    );
  }

  Widget _buildSkeletonCard(SeraThemeExtension ciloria) {
    return Container(
      height: 140,

      decoration: BoxDecoration(
        color: ciloria.cardFill,

        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      ),

      padding: const EdgeInsets.all(SeraColors.spacingMd),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            height: 14,

            width: 120,

            decoration: BoxDecoration(
              color: SeraColors.creamDark,

              borderRadius: BorderRadius.circular(8),
            ),
          ),

          const SizedBox(height: SeraColors.spacingMd),

          Container(
            height: 10,

            width: double.infinity,

            decoration: BoxDecoration(
              color: SeraColors.creamDark,

              borderRadius: BorderRadius.circular(8),
            ),
          ),

          const SizedBox(height: SeraColors.spacingSm),

          Container(
            height: 10,

            width: 220,

            decoration: BoxDecoration(
              color: SeraColors.creamDark,

              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRoutineState(
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.spa_outlined,
            size: 64,
            color: colorScheme.primary,
          ),
          const SizedBox(height: SeraColors.spacingMd),
          Text(
            l10n.homeEmptyRoutineTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: SeraColors.spacingSm),
          Text(
            l10n.homeEmptyRoutineBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: SeraColors.spacingMd),
          FilledButton(
            onPressed: () => _loadRoutine(force: true),
            child: Text(l10n.homeRetry),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    ThemeData theme,

    ColorScheme colorScheme,

    AppLocalizations l10n,

    String message,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SeraColors.spacingLg),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(
              Icons.cloud_off_outlined,

              size: 48,

              color: colorScheme.onSurfaceVariant,
            ),

            const SizedBox(height: SeraColors.spacingSm + 2),

            Text(
              l10n.localizeServerMessage(message),

              textAlign: TextAlign.start,

              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: SeraColors.spacingMd),

            FilledButton(
              onPressed: () {
                _loadRoutine(force: true);
              },

              child: Text(l10n.homeRetry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleRoutineHeader(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, dynamic>? profile,
    Routine routine,
  ) {
    final phaseKey = (routine.cyclePhase.isNotEmpty &&
            routine.cyclePhase != 'normal')
        ? routine.cyclePhase
        : RoutineStorage.resolveCyclePhaseKey(profile);
    final phase = cyclePhaseFromKey(phaseKey);
    if (phase == null) {
      return const SizedBox.shrink();
    }

    final showBanner = routine.cycleAdjusted &&
        phase != CyclePhase.ovulation &&
        _cycleBannerVisible &&
        (_cycleBannerPhaseKey == null || _cycleBannerPhaseKey == phaseKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CyclePhaseBadge(
              phase: phase,
              onTap: showBanner
                  ? null
                  : (routine.cycleAdjusted && phase != CyclePhase.ovulation)
                      ? () => _restoreCycleBanner(phaseKey)
                      : null,
            ),
            if (!showBanner &&
                routine.cycleAdjusted &&
                phase != CyclePhase.ovulation) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.routineCycleBannerShowAgain,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                ),
              ),
            ],
          ],
        ),
        if (showBanner) ...[
          const SizedBox(height: SeraColors.spacingSm),
          CycleRoutineBanner(
            phase: phase,
            onDismiss: () => _dismissCycleBanner(phaseKey),
          ),
        ],
      ],
    );
  }

  bool _productsTabSelected(RoutineProvider routineProvider) {
    if (routineProvider.hasProductsRoutine) {
      return routineProvider.activeSource == RoutineSource.products;
    }
    return _productsTabRequested;
  }

  bool _productsTabIsEmpty(RoutineProvider routineProvider) {
    if (!_productsTabSelected(routineProvider)) {
      return false;
    }
    final routine = routineProvider.routine;
    if (!routineProvider.hasProductsRoutine || routine == null) {
      return true;
    }
    return routine.morningSteps.isEmpty && routine.nightSteps.isEmpty;
  }

  bool _showsRoutineUpdatesNote(Routine routine) {
    final phase = routine.cyclePhase.trim();
    return phase.isNotEmpty && phase != 'normal';
  }

  Future<void> _openOwnedProductsBuilder() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OwnedProductsRoutineScreen(),
      ),
    );
  }

  Widget _buildProductsRoutineEmptyCard(
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Card(
      key: const Key('home_products_routine_empty'),
      child: Padding(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.homeProductsRoutineEmptyBody,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            FilledButton.icon(
              key: const Key('home_products_empty_cta'),
              onPressed: _openOwnedProductsBuilder,
              icon: const Icon(Icons.inventory_2_outlined),
              label: Text(l10n.homeOwnedProductsButton),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutineSourceSwitcher(
    BuildContext context,

    AppLocalizations l10n,

    RoutineProvider routineProvider,
  ) {
    if (routineProvider.hasProfileRoutine) {
      return SegmentedButton<RoutineSource>(
        key: const Key('home_routine_source_switcher'),
        segments: [
          ButtonSegment(
            value: RoutineSource.profile,

            label: Text(l10n.homeRoutineSourceProfile),

            icon: const Icon(Icons.person_outline, size: 18),
          ),

          ButtonSegment(
            value: RoutineSource.products,

            label: Text(l10n.homeRoutineSourceProducts),

            icon: const Icon(Icons.inventory_2_outlined, size: 18),
          ),
        ],

        selected: {
          _productsTabSelected(routineProvider)
              ? RoutineSource.products
              : RoutineSource.profile,
        },

        onSelectionChanged: (selection) {
          final source = selection.first;

          setState(() {
            _productsTabRequested = source == RoutineSource.products;
          });
          if (source == RoutineSource.profile) {
            routineProvider.switchToProfileRoutine();
          } else {
            routineProvider.switchToProductsRoutine();
          }
        },
      );
    }

    if (routineProvider.activeSource == RoutineSource.products &&
        routineProvider.hasProfileRoutine) {
      return Align(
        alignment: AlignmentDirectional.centerStart,

        child: TextButton.icon(
          onPressed: () => routineProvider.switchToProfileRoutine(),

          icon: const Icon(Icons.swap_horiz),

          label: Text(l10n.homeSwitchToProfileRoutine),
        ),
      );
    }

    if (routineProvider.activeSource == RoutineSource.profile &&
        routineProvider.hasProductsRoutine) {
      return Align(
        alignment: AlignmentDirectional.centerStart,

        child: TextButton.icon(
          onPressed: () => routineProvider.switchToProductsRoutine(),

          icon: const Icon(Icons.inventory_2_outlined),

          label: Text(l10n.homeSwitchToProductsRoutine),
        ),
      );
    }

    return const SizedBox.shrink();
  }

}

class _PointsChip extends StatelessWidget {
  const _PointsChip({
    required this.spendable,
    required this.streak,
    required this.onTap,
  });

  final int spendable;
  final int streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics =
        context.l10n.pointsChipSemantics(spendable, streak);
    return Semantics(
      button: true,
      label: semantics,
      child: Material(
        color: SeraColors.surfaceWhite.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 20,
                        color: SeraColors.blushPinkDeep,
                      ),
                      const SizedBox(width: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$spendable',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: SeraColors.blushPinkDeep,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (streak > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 20,
                          color: SeraColors.darkSage,
                        ),
                        const SizedBox(width: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$streak',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: SeraColors.darkSage,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmailVerifyBanner extends StatelessWidget {
  const _EmailVerifyBanner({required this.onResend});

  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.morningAccent.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.warmOrange.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mark_email_unread_outlined,
              color: SeraColors.warmOrange),
          const SizedBox(width: SeraColors.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeVerifyEmailBanner,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                        color: SeraColors.textBody,
                      ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => onResend(),
                    child: Text(l10n.homeVerifyEmailResend),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeGreetingAvatar extends StatelessWidget {
  const _HomeGreetingAvatar({required this.name, required this.vip});

  final String name;
  final bool vip;

  String _initials() {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final s = parts.first;
      return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
    }
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final avatar = context.watch<AvatarProvider>();
    final path = avatar.avatarPath;
    final initials = _initials();
    final borderColor = vip
        ? SeraColors.vipGold
        : colorScheme.primary.withValues(alpha: 0.35);

    Widget child;
    if (path != null && File(path).existsSync()) {
      child = ClipOval(
        child: Image.file(
          File(path),
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(colorScheme, initials),
        ),
      );
    } else {
      child = _fallback(colorScheme, initials);
    }

    return Container(
      key: const Key('home_greeting_avatar'),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surface,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _fallback(ColorScheme colorScheme, String initials) {
    if (initials.isNotEmpty) {
      return Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: vip ? SeraColors.vipGoldDeep : colorScheme.primary,
          ),
        ),
      );
    }
    return Icon(
      vip ? Icons.workspace_premium_rounded : Icons.person_outline_rounded,
      size: 22,
      color: vip ? SeraColors.vipGoldDeep : colorScheme.primary,
    );
  }
}
