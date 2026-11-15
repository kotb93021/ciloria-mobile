// PROMPT 54 — shared fakes for REAL HomeScreen tests (not a test file).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/routine_source.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/models/treatment_course.dart';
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
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Routine homeRoutine({
  List<String> morning = const ['Cleanse', 'Moisturize'],
  List<String> night = const ['Cleanse', 'Treat'],
  String cyclePhase = 'normal',
}) =>
    Routine(
      skinType: 'oily',
      skinConcern: 'acne',
      morningSteps: morning,
      nightSteps: night,
      expertAdvice: '',
      cyclePhase: cyclePhase,
    );

CareCourse homeCareCourse({List<String> focusCategories = const []}) {
  final now = DateTime.now();
  return CareCourse(
    id: 1,
    userId: '42',
    kind: CareCourseKind.care,
    title: 'Course',
    startedAt: now.subtract(const Duration(days: 2)),
    endsAt: now.add(const Duration(days: 26)),
    durationWeeks: 4,
    durationDays: 28,
    focusAreas: [
      for (final c in focusCategories)
        CareCourseFocusArea(
          category: c,
          concerns: const ['acne'],
          concernLabels: const [],
          reason: '',
          lookFor: const [],
        ),
    ],
    weeklyOutline: const [],
    disclaimer: '',
    goalLabels: const [],
    faceScanId: 9,
  );
}

class HomeSeededAuth extends AuthProvider {
  @override
  String? get token => 'test-token';
  @override
  String? get userId => '42';
  @override
  String? get email => 'omar@example.com';
  @override
  bool get isAuthenticated => true;
  @override
  bool get emailVerified => true;
  @override
  bool get isInitialized => true;
  @override
  String get displayFirstName => 'Omar';
}

class HomeSeededRoutine extends RoutineProvider {
  HomeSeededRoutine({this.profileRoutine, this.productsRoutine}) {
    _active = productsRoutine != null && profileRoutine == null
        ? RoutineSource.products
        : RoutineSource.profile;
  }

  final Routine? profileRoutine;
  final Routine? productsRoutine;
  late RoutineSource _active;

  @override
  Routine? get routine => _active == RoutineSource.products
      ? (productsRoutine ?? profileRoutine)
      : (profileRoutine ?? productsRoutine);
  @override
  RoutineSource get activeSource => _active;
  @override
  bool get hasProfileRoutine => profileRoutine != null;
  @override
  bool get hasProductsRoutine => productsRoutine != null;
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

  @override
  Future<void> switchToProfileRoutine() async {
    if (profileRoutine == null) return;
    _active = RoutineSource.profile;
    notifyListeners();
  }

  @override
  Future<void> switchToProductsRoutine() async {
    if (productsRoutine == null) return;
    _active = RoutineSource.products;
    notifyListeners();
  }
}

class HomeQuietPoints extends PointsProvider {
  @override
  bool get isAvailable => false;
  @override
  bool get isLoading => false;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> bootstrap({
    required String token,
    required String userId,
    String languageCode = 'en',
  }) async {}
}

class HomeQuietIrritation extends IrritationProvider {
  @override
  Future<void> load(String? userId) async {}
  @override
  Future<void> refresh() async {}
}

class HomeQuietSafety extends RoutineSafetyProvider {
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

class HomeSeededHistory extends ScanHistoryProvider {
  HomeSeededHistory(this._seed);
  final List<ScanHistoryItem> _seed;

  @override
  List<ScanHistoryItem> get items => _seed;
  @override
  List<ScanHistoryItem> itemsWithinDays(int days) => _seed;
  @override
  Future<void> loadHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
    int? days,
  }) async {}
}

class HomeSeededTreatment extends TreatmentCourseProvider {
  HomeSeededTreatment(this._course);
  final TreatmentCourse? _course;

  @override
  TreatmentCourse? get course => _course;
  @override
  Future<void> load(String? userId) async {}
}

class HomeSeededCare extends CareCourseProvider {
  HomeSeededCare(this._course);
  final CareCourse? _course;

  @override
  CareCourse? get course => _course;
  @override
  bool get hasActiveCourse => _course?.isActive ?? false;
  @override
  Future<void> load(
    String? userId, {
    String? token,
    String languageCode = 'en',
    String? countryCode,
  }) async {}
}

Future<void> pumpHome(
  WidgetTester tester, {
  String locale = 'en',
  Routine? profileRoutine,
  Routine? productsRoutine,
  List<ScanHistoryItem> history = const [],
  CareCourse? careCourse,
  TreatmentCourse? treatmentCourse,
  // PROMPT 55A: seeded profile provider + extra mock prefs (additive).
  ProfileProvider? profileProvider,
  Map<String, Object> extraPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'home_showcase_seen_v2': true,
    'app_locale_code': locale,
    'app_language': locale,
    'language_chosen': true,
    ...extraPrefs,
  });
  final language = LanguageProvider();
  await language.setLocale(Locale(locale));

  tester.view.physicalSize = const Size(400, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(value: language),
        ChangeNotifierProvider<AuthProvider>(create: (_) => HomeSeededAuth()),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => profileProvider ?? ProfileProvider(),
        ),
        ChangeNotifierProvider<ScanProvider>(create: (_) => ScanProvider()),
        ChangeNotifierProvider<RoutineProvider>(
          create: (_) => HomeSeededRoutine(
            profileRoutine: profileRoutine,
            productsRoutine: productsRoutine,
          ),
        ),
        ChangeNotifierProvider<PointsProvider>(
          create: (_) => HomeQuietPoints(),
        ),
        ChangeNotifierProvider<IrritationProvider>(
          create: (_) => HomeQuietIrritation(),
        ),
        ChangeNotifierProvider<RoutineSafetyProvider>(
          create: (_) => HomeQuietSafety(),
        ),
        ChangeNotifierProvider<ScanHistoryProvider>(
          create: (_) => HomeSeededHistory(history),
        ),
        ChangeNotifierProvider<TreatmentCourseProvider>(
          create: (_) => HomeSeededTreatment(treatmentCourse),
        ),
        ChangeNotifierProvider<CareCourseProvider>(
          create: (_) => HomeSeededCare(careCourse),
        ),
        ChangeNotifierProvider<AvatarProvider>(
          create: (_) => AvatarProvider(),
        ),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: const HomeScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}
