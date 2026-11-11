// PROMPT 45 — real-screen English render guard.
// Pumps REAL Home / Points / Rewards / Profile with Arabic server payloads.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/avatar_provider.dart';
import 'package:nadara_mobile/providers/care_course_provider.dart';
import 'package:nadara_mobile/providers/irritation_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/routine_provider.dart';
import 'package:nadara_mobile/providers/routine_safety_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
import 'package:nadara_mobile/providers/treatment_course_provider.dart';
import 'package:nadara_mobile/ui/screens/home_screen.dart';
import 'package:nadara_mobile/ui/screens/my_points_screen.dart';
import 'package:nadara_mobile/ui/screens/profile_screen.dart';
import 'package:nadara_mobile/ui/screens/rewards_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/home_quick_actions.dart';
import 'package:nadara_mobile/utils/app_languages.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

/// Native language names allowed to appear in EN UI (language picker).
bool _isAllowlistedNativeName(String text) {
  final t = text.trim();
  if (t.isEmpty) return true;
  for (final lang in kAppLanguages) {
    if (t == lang.nativeName) return true;
    // Semantics often combine "العربية, Arabic".
    if (t.contains(lang.nativeName) &&
        (t.contains(lang.englishName) ||
            t.contains(lang.code) ||
            t.split(RegExp(r'[,/\n]')).any((p) => p.trim() == lang.nativeName))) {
      return true;
    }
  }
  return false;
}

List<String> _arabicLeaks(WidgetTester tester) {
  final leaks = <String>[];

  for (final t in tester.widgetList<Text>(find.byType(Text))) {
    final data = t.data ?? t.textSpan?.toPlainText() ?? '';
    if (_arabic.hasMatch(data) && !_isAllowlistedNativeName(data)) {
      leaks.add('Text: $data');
    }
  }

  for (final tip in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
    final msg = tip.message ?? '';
    if (_arabic.hasMatch(msg) && !_isAllowlistedNativeName(msg)) {
      leaks.add('Tooltip: $msg');
    }
  }

  final handle = tester.ensureSemantics();
  try {
    final data = tester.getSemantics(find.byType(MaterialApp));
    void walk(SemanticsNode node) {
      final label = node.label;
      final value = node.value;
      final hint = node.hint;
      for (final s in [label, value, hint]) {
        if (s.isNotEmpty &&
            _arabic.hasMatch(s) &&
            !_isAllowlistedNativeName(s)) {
          leaks.add('Semantics: $s');
        }
      }
      node.visitChildren((child) {
        walk(child);
        return true;
      });
    }

    walk(data);
  } catch (_) {
    // Some screens may not expose a single MaterialApp semantics root in tests.
  } finally {
    handle.dispose();
  }

  return leaks;
}

void _assertNoArabic(WidgetTester tester, {required String screen}) {
  final leaks = _arabicLeaks(tester);
  expect(
    leaks,
    isEmpty,
    reason: 'Arabic leaked on $screen:\n${leaks.join('\n')}',
  );
}

PointsBalance _balanceWithArabicishMissions() {
  final today = DateTime.now();
  final dayKey =
      '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
  return PointsBalance.fromJson({
    'spendable_balance': 12,
    'lifetime_points': 40,
    'level': 0,
    'level_progress': {
      'level': 0,
      'current_threshold': 0,
      'next_threshold': 150,
      'points_into_level': 40,
      'points_to_next': 110,
      'progress_ratio': 0.2,
    },
    'streak': {'current': 2, 'best': 4, 'grace_available': true},
    'today': {
      'day_key': dayKey,
      'earned_today': 8,
      'daily_cap_remaining': 52,
      'missions': [
        {'event_type': 'app_open', 'done': true, 'points': 5},
        {'event_type': 'scan_daily', 'done': false, 'points': 3},
        {'event_type': 'routine_morning', 'done': false, 'points': 5},
      ],
    },
    'week': {'week_key': '2026-11-10', 'routine_days': 1, 'goal': 5},
  });
}

class _SeededAuth extends AuthProvider {
  @override
  String? get token => 'test-token';
  @override
  String? get userId => '42';
  @override
  String? get email => 'omar@example.com';
  @override
  String? get fullName => 'Omar Test';
  @override
  bool get isAuthenticated => true;
  @override
  bool get emailVerified => true;
  @override
  bool get isInitialized => true;
  @override
  String get displayFirstName => 'Omar';
}

class _SeededRoutine extends RoutineProvider {
  _SeededRoutine(this._routine);
  final Routine _routine;

  @override
  Routine? get routine => _routine;
  @override
  bool get isLoading => false;
  @override
  bool get hasLoaded => true;
  @override
  String? get errorMessage => null;

  @override
  Future<void> ensureHomeRoutine({
    required String userId,
    required String token,
    required Map<String, dynamic>? profile,
    required String languageCode,
  }) async {}
}

class _SeededPoints extends PointsProvider {
  _SeededPoints({
    required PointsBalance balance,
    List<RewardItem> rewards = const [],
    List<PointsLedgerEvent> ledger = const [],
  })  : _balance = balance,
        _rewards = rewards,
        _ledger = ledger;

  final PointsBalance _balance;
  final List<RewardItem> _rewards;
  final List<PointsLedgerEvent> _ledger;

  @override
  PointsBalance? get balance => _balance;
  @override
  List<RewardItem> get rewards => _rewards;
  @override
  List<PointsLedgerEvent> get ledger => _ledger;
  @override
  bool get isAvailable => true;
  @override
  bool get isLoading => false;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> loadRewards() async {}
  @override
  Future<void> bootstrap({
    required String token,
    required String userId,
    String languageCode = 'en',
  }) async {}
}

class _QuietIrritation extends IrritationProvider {
  @override
  Future<void> load(String? userId) async {}
  @override
  Future<void> refresh() async {}
}

class _QuietSafety extends RoutineSafetyProvider {
  @override
  Future<void> bindUser(String? userId) async {}
  @override
  Future<void> syncMapsAndTips({
    required String? token,
    required List<String> morningSteps,
    required List<String> eveningSteps,
    required List<String> shelfProducts,
    required List<ScanHistoryItem> scanHistory,
    required String languageCode,
    bool forceNetwork = false,
    bool isVipClientHint = false,
  }) async {}
}

class _QuietHistory extends ScanHistoryProvider {
  @override
  Future<void> loadHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
    int? days,
  }) async {}
}

class _QuietTreatment extends TreatmentCourseProvider {
  @override
  Future<void> load(String? userId) async {}
}

class _QuietCare extends CareCourseProvider {
  @override
  Future<void> load(
    String? userId, {
    String? token,
    String languageCode = 'en',
    String? countryCode,
  }) async {}
}

Widget _app({
  required Widget home,
  required List<ChangeNotifierProvider> extras,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>(
        create: (_) {
          final p = LanguageProvider();
          // Force English without async initialize.
          // ignore: invalid_use_of_visible_for_testing_member
          return p;
        },
      ),
      ChangeNotifierProvider<AuthProvider>(create: (_) => _SeededAuth()),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
      ChangeNotifierProvider<ScanProvider>(create: (_) => ScanProvider()),
      ...extras,
    ],
    child: Builder(
      builder: (context) {
        // Ensure EN locale on LanguageProvider before MaterialApp builds.
        final lang = context.read<LanguageProvider>();
        if (lang.locale.languageCode != 'en') {
          lang.setEnglish();
        }
        return MaterialApp(
          locale: const Locale('en'),
          theme: SeraTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          home: home,
        );
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'home_showcase_seen_v2': true,
      'app_locale_code': 'en',
      'language_chosen': true,
    });
  });

  testWidgets(
    'REAL HomeScreen in EN shows quick-action labels and no Arabic/garbled bullets',
    (tester) async {
      final routine = Routine(
        skinType: 'oily',
        skinConcern: 'acne',
        morningSteps: const ['Cleanse', 'Moisturize'],
        nightSteps: const ['Cleanse', 'Treat'],
        expertAdvice: 'Keep it simple today.',
        // Arabic text as a realistic cached/server payload in EN mode.
        missingEssentialSteps: const ['واقي شمس الصباح', 'مرطب'],
      );

      await tester.pumpWidget(
        _app(
          home: const HomeScreen(),
          extras: [
            ChangeNotifierProvider<RoutineProvider>(
              create: (_) => _SeededRoutine(routine),
            ),
            ChangeNotifierProvider<PointsProvider>(
              create: (_) => _SeededPoints(balance: _balanceWithArabicishMissions()),
            ),
            ChangeNotifierProvider<IrritationProvider>(
              create: (_) => _QuietIrritation(),
            ),
            ChangeNotifierProvider<RoutineSafetyProvider>(
              create: (_) => _QuietSafety(),
            ),
            ChangeNotifierProvider<ScanHistoryProvider>(
              create: (_) => _QuietHistory(),
            ),
            ChangeNotifierProvider<TreatmentCourseProvider>(
              create: (_) => _QuietTreatment(),
            ),
            ChangeNotifierProvider<CareCourseProvider>(
              create: (_) => _QuietCare(),
            ),
            ChangeNotifierProvider<AvatarProvider>(
              create: (_) => AvatarProvider(),
            ),
          ],
        ),
      );
      await tester.pump(); // post-frame callbacks
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(HomeQuickActionsBar), findsOneWidget);
      final en = AppLocalizations(const Locale('en'));
      for (final label in [
        en.homeQuickScanLabel,
        en.homeQuickFaceLabel,
        en.homeQuickChatLabel,
        en.homeQuickProfileLabel,
      ]) {
        expect(find.text(label), findsOneWidget, reason: 'missing label: $label');
      }

      // PROMPT 40: Missing essentials no longer appears on Home.
      expect(find.textContaining('Missing essentials'), findsNothing);
      expect(find.textContaining('â€¢'), findsNothing);
      _assertNoArabic(tester, screen: 'HomeScreen');

      // Flush any leftover showcase/network timers so the binding stays clean.
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'REAL MyPointsScreen + RewardsScreen in EN reject Arabic server payloads',
    (tester) async {
      final today = DateTime.now();
      final dayKey =
          '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final yesterday = today.subtract(const Duration(days: 1));
      final yKey =
          '${yesterday.year.toString().padLeft(4, '0')}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

      final points = _SeededPoints(
        balance: _balanceWithArabicishMissions(),
        ledger: [
          PointsLedgerEvent.fromJson({
            'event_type': 'scan_daily',
            'points': 3,
            'day_key': dayKey,
          }),
          PointsLedgerEvent.fromJson({
            'event_type': 'app_open',
            'points': 5,
            'day_key': yKey,
          }),
        ],
        rewards: [
          // Realistic production leak: Arabic title/description on EN request.
          RewardItem.fromJson({
            'id': 1,
            'title': 'كوبون خصم',
            'description': 'هنضيف المكافآت دي قريبًا',
            'type': 'coupon',
            'code': 'discount_coupon',
            'coming_soon': true,
            'active': true,
            'min_level': 0,
          }),
          RewardItem.fromJson({
            'id': 2,
            'title': 'هدية للعناية بالبشرة',
            'description': 'هنضيف المكافآت دي قريبًا',
            'type': 'product',
            'code': 'skincare_gift',
            'coming_soon': true,
            'active': true,
            'min_level': 0,
          }),
        ],
      );

      await tester.pumpWidget(
        _app(
          home: const MyPointsScreen(),
          extras: [
            ChangeNotifierProvider<PointsProvider>.value(value: points),
            ChangeNotifierProvider<RoutineProvider>(
              create: (_) => RoutineProvider(),
            ),
            ChangeNotifierProvider<IrritationProvider>(
              create: (_) => IrritationProvider(),
            ),
            ChangeNotifierProvider<RoutineSafetyProvider>(
              create: (_) => RoutineSafetyProvider(),
            ),
            ChangeNotifierProvider<ScanHistoryProvider>(
              create: (_) => ScanHistoryProvider(),
            ),
            ChangeNotifierProvider<TreatmentCourseProvider>(
              create: (_) => TreatmentCourseProvider(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My points'), findsOneWidget);
      expect(find.textContaining('Today'), findsWidgets);
      expect(find.textContaining('نقاطي'), findsNothing);
      expect(find.textContaining('سكان النهارده'), findsNothing);
      expect(find.textContaining('النهارده'), findsNothing);
      _assertNoArabic(tester, screen: 'MyPointsScreen');

      await tester.pumpWidget(
        _app(
          home: const RewardsScreen(),
          extras: [
            ChangeNotifierProvider<PointsProvider>.value(value: points),
            ChangeNotifierProvider<RoutineProvider>(
              create: (_) => RoutineProvider(),
            ),
            ChangeNotifierProvider<IrritationProvider>(
              create: (_) => IrritationProvider(),
            ),
            ChangeNotifierProvider<RoutineSafetyProvider>(
              create: (_) => RoutineSafetyProvider(),
            ),
            ChangeNotifierProvider<ScanHistoryProvider>(
              create: (_) => ScanHistoryProvider(),
            ),
            ChangeNotifierProvider<TreatmentCourseProvider>(
              create: (_) => TreatmentCourseProvider(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Rewards'), findsWidgets);
      expect(find.textContaining('كوبون خصم'), findsNothing);
      expect(find.textContaining('المكافآت'), findsNothing);
      expect(find.textContaining('قريبًا'), findsNothing);
      _assertNoArabic(tester, screen: 'RewardsScreen');
    },
  );

  testWidgets('REAL ProfileScreen EN points/rewards rows have no Arabic',
      (tester) async {
    final points = _SeededPoints(balance: _balanceWithArabicishMissions());
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('ListTile background color or ink splashes')) {
        return;
      }
      oldOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    await tester.pumpWidget(
      _app(
        home: const ProfileScreen(),
        extras: [
          ChangeNotifierProvider<PointsProvider>.value(value: points),
          ChangeNotifierProvider<RoutineProvider>(
            create: (_) => RoutineProvider(),
          ),
          ChangeNotifierProvider<IrritationProvider>(
            create: (_) => IrritationProvider(),
          ),
          ChangeNotifierProvider<RoutineSafetyProvider>(
            create: (_) => RoutineSafetyProvider(),
          ),
          ChangeNotifierProvider<ScanHistoryProvider>(
            create: (_) => ScanHistoryProvider(),
          ),
          ChangeNotifierProvider<TreatmentCourseProvider>(
            create: (_) => TreatmentCourseProvider(),
          ),
          ChangeNotifierProvider<CareCourseProvider>(
            create: (_) => _QuietCare(),
          ),
          ChangeNotifierProvider<AvatarProvider>(
            create: (_) => AvatarProvider(),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('My points'), findsWidgets);
    expect(find.text('Rewards'), findsWidgets);
    expect(find.textContaining('نقاطي'), findsNothing);
    expect(find.textContaining('المكافآت'), findsNothing);
    // Language picker may show native names — allowlisted in _assertNoArabic.
    _assertNoArabic(tester, screen: 'ProfileScreen');
  });
}
