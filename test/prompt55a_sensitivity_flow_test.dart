// PROMPT 55A — widget tests: onboarding (3 branches, trigger screen), profile
// edit + summary, one-time Home card, scan-report trigger rows.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/sensitivity_choice.dart';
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
import 'package:nadara_mobile/ui/screens/onboarding_screen.dart';
import 'package:nadara_mobile/ui/screens/profile_screen.dart';
import 'package:nadara_mobile/ui/screens/sensitivity_edit_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prompt54_home_harness.dart';

const _cardKey = 'sensitivity_card_seen_42';

/// Records what the app sends; serves a mutable profile back.
class _FakeApi extends ApiService {
  _FakeApi({this.profile});

  Map<String, dynamic>? profile;
  Map<String, dynamic>? lastCreate;
  Map<String, dynamic>? lastPatch;

  @override
  Future<Map<String, dynamic>?> getSkinProfile(
    String token, {
    String languageCode = 'ar',
  }) async =>
      profile;

  @override
  Future<Map<String, dynamic>> createSkinProfile({
    required String token,
    required Map<String, dynamic> data,
    String languageCode = 'ar',
  }) async {
    lastCreate = Map<String, dynamic>.from(data);
    profile = {...data, 'user_id': '42'};
    return profile!;
  }

  @override
  Future<Map<String, dynamic>> updateSkinAttributes({
    required String token,
    required String skinType,
    required String sensitivityLevel,
    String? sensitivityMode,
    List<String>? sensitivityTriggers,
    String languageCode = 'ar',
  }) async {
    lastPatch = skinAttributesPayload(
      skinType: skinType,
      sensitivityLevel: sensitivityLevel,
      sensitivityMode: sensitivityMode,
      sensitivityTriggers: sensitivityTriggers,
    );
    profile = {...?profile, ...lastPatch!};
    return profile!;
  }
}

class _QuietPoints extends PointsProvider {
  @override
  bool get isAvailable => false;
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
  @override
  Future<void> refreshAndAnnounceDelta({
    required String label,
    String? eventTypeHint,
  }) async {}
}

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.root);
  final Directory root;
  @override
  Future<String?> getApplicationDocumentsPath() async => root.path;
  @override
  Future<String?> getTemporaryPath() async => root.path;
  @override
  Future<String?> getApplicationSupportPath() async => root.path;
  @override
  Future<String?> getLibraryPath() async => root.path;
  @override
  Future<String?> getDownloadsPath() async => root.path;
}

const _delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Future<ProfileProvider> _seededProfile(
  _FakeApi api,
) async {
  final p = ProfileProvider(apiService: api);
  await p.checkProfile('t');
  return p;
}

Map<String, dynamic> _profileMap({
  String? mode,
  List<String> triggers = const [],
  String level = 'low',
}) =>
    {
      'user_id': '42',
      'skin_type': 'oily',
      'sensitivity_level': level,
      'sensitivity_mode': ?mode,
      'sensitivity_triggers': triggers,
      'cycle_length': 28,
      'period_length': 5,
    };

/// The wide test font (Ahem) overflows the onboarding footer row by 16px;
/// same known-noise filter the other real-screen tests use. Layout is
/// untouched by this PROMPT.
void _silenceKnownNoise() {
  final oldOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    final msg = details.exceptionAsString();
    if (msg.contains('ListTile background color or ink splashes') ||
        msg.contains('A RenderFlex overflowed') ||
        msg.contains('No MediaQuery')) {
      return;
    }
    oldOnError?.call(details);
  };
}

void _bigView(WidgetTester tester, {double h = 1400}) {
  tester.view.physicalSize = Size(400, h);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required Widget home,
  required ProfileProvider profile,
  Locale locale = const Locale('en'),
}) async {
  final language = LanguageProvider();
  await language.setLocale(locale);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(value: language),
        ChangeNotifierProvider<AuthProvider>(create: (_) => HomeSeededAuth()),
        ChangeNotifierProvider<ProfileProvider>.value(value: profile),
        ChangeNotifierProvider<PointsProvider>(create: (_) => _QuietPoints()),
      ],
      child: MaterialApp(
        locale: locale,
        theme: SeraTheme.light,
        localizationsDelegates: _delegates,
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: home,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<FilledButton>(find.byKey(Key(key))).onPressed != null;

Future<void> _tapNext(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('onboarding_next')));
  await tester.pumpAndSettle();
}

Future<void> _pickDate(WidgetTester tester, Finder field) async {
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

int _progressSegments(WidgetTester tester) => tester
    .widgetList(find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('onboarding_progress_'),
    ))
    .length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = AppLocalizations(const Locale('en'));
  final ar = AppLocalizations(const Locale('ar'));

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'app_locale_code': 'en',
      'language_chosen': true,
    });
  });

  // ---------------------------------------------------------------- onboarding

  group('onboarding — 3 sensitivity options', () {
    Future<_FakeApi> toSensitivityStep(WidgetTester tester) async {
      _silenceKnownNoise();
      _bigView(tester);
      final api = _FakeApi();
      await _pumpApp(
        tester,
        home: const OnboardingScreen(),
        profile: ProfileProvider(apiService: api),
      );
      await tester.tap(find.text(en.skinTypeShort('oily')));
      await tester.pump();
      await _tapNext(tester);
      return api;
    }

    testWidgets('step shows exactly the 3 approved options (EN)', (tester) async {
      await toSensitivityStep(tester);
      expect(find.text(en.sensitivityAllTitle), findsOneWidget);
      expect(find.text(en.sensitivityAllSub), findsOneWidget);
      expect(find.text(en.sensitivityNoneTitle), findsOneWidget);
      expect(find.text(en.sensitivityNoneSub), findsOneWidget);
      expect(find.text(en.sensitivitySpecificTitle), findsOneWidget);
      expect(find.text(en.sensitivitySpecificSub), findsOneWidget);
      expect(find.byKey(const Key('sensitivity_option_all')), findsOneWidget);
      expect(find.byKey(const Key('sensitivity_option_none')), findsOneWidget);
      expect(
        find.byKey(const Key('sensitivity_option_specific')),
        findsOneWidget,
      );
    });

    testWidgets('step shows the approved Arabic copy', (tester) async {
      _bigView(tester);
      await _pumpApp(
        tester,
        home: const OnboardingScreen(),
        profile: ProfileProvider(apiService: _FakeApi()),
        locale: const Locale('ar'),
      );
      await tester.tap(find.text(ar.skinTypeShort('oily')));
      await tester.pump();
      await _tapNext(tester);
      expect(find.text('أيوه، بشرتي حساسة'), findsOneWidget);
      expect(find.text('لأ، مش حساسة'), findsOneWidget);
      expect(find.text('حساسة من حاجات معيّنة بس'), findsOneWidget);
    });

    testWidgets('Next without a choice stays on the step', (tester) async {
      await toSensitivityStep(tester);
      await _tapNext(tester);
      expect(find.text(en.sensitivityAllTitle), findsOneWidget);
      expect(find.text(en.onboardingStepAgeTitle), findsNothing);
    });

    for (final mode in ['all', 'none']) {
      testWidgets('"$mode" skips the trigger screen (4 progress segments)',
          (tester) async {
        await toSensitivityStep(tester);
        await tester.tap(find.byKey(Key('sensitivity_option_$mode')));
        await tester.pump();
        expect(_progressSegments(tester), 4);
        await _tapNext(tester);
        expect(find.text(en.onboardingStepAgeTitle), findsOneWidget);
        expect(find.byType(FilterChip), findsNothing);
        expect(find.text(en.sensitivityTriggersTitle), findsNothing);
      });
    }

    testWidgets('"specific" + Next opens the multi-select (5 segments, 5 chips)',
        (tester) async {
      await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pump();
      expect(_progressSegments(tester), 5);
      await _tapNext(tester);

      expect(find.text(en.sensitivityTriggersTitle), findsOneWidget);
      expect(find.text(en.sensitivityTriggersSubtitle), findsOneWidget);
      expect(find.byType(FilterChip), findsNWidgets(5));

      // Exactly the 5 approved labels, in the approved order.
      final labels = tester
          .widgetList<FilterChip>(find.byType(FilterChip))
          .map((c) => (c.label as Text).data)
          .toList();
      expect(labels, [
        for (final code in kSensitivityTriggerCodes)
          en.sensitivityTriggerLabel(code),
      ]);
      final ys = [
        for (final code in kSensitivityTriggerCodes)
          tester.getTopLeft(find.byKey(Key('sensitivity_trigger_$code'))),
      ];
      // Wrap flows row by row: never above the previous chip's row.
      for (var i = 1; i < ys.length; i++) {
        expect(ys[i].dy >= ys[i - 1].dy, isTrue);
      }
    });

    testWidgets('trigger screen: Next disabled until >= 1 chip', (tester) async {
      await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pump();
      await _tapNext(tester);

      expect(_enabled(tester, 'onboarding_next'), isFalse);
      // Tapping the disabled button does not advance.
      await tester.tap(
        find.byKey(const Key('onboarding_next')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text(en.sensitivityTriggersTitle), findsOneWidget);

      await tester.tap(find.byKey(const Key('sensitivity_trigger_fragrance')));
      await tester.pump();
      expect(_enabled(tester, 'onboarding_next'), isTrue);

      // Un-selecting the last chip disables Next again.
      await tester.tap(find.byKey(const Key('sensitivity_trigger_fragrance')));
      await tester.pump();
      expect(_enabled(tester, 'onboarding_next'), isFalse);
    });

    testWidgets('Back preserves the choice and the selected chips',
        (tester) async {
      await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pump();
      await _tapNext(tester);
      await tester.tap(find.byKey(const Key('sensitivity_trigger_fragrance')));
      await tester.tap(find.byKey(const Key('sensitivity_trigger_acids')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('onboarding_back')));
      await tester.pumpAndSettle();
      expect(find.text(en.sensitivityAllTitle), findsOneWidget);
      final specific = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(const Key('sensitivity_option_specific')),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        (specific.decoration! as BoxDecoration).color,
        SeraColors.lightPink,
        reason: 'specific card is still selected',
      );
      expect(_progressSegments(tester), 5);

      await _tapNext(tester);
      bool selected(String code) => tester
          .widget<FilterChip>(find.byKey(Key('sensitivity_trigger_$code')))
          .selected;
      expect(selected('fragrance'), isTrue);
      expect(selected('acids'), isTrue);
      expect(selected('vitamin_c'), isFalse);
      expect(selected('retinoids'), isFalse);
      expect(selected('essential_oils'), isFalse);
      expect(_enabled(tester, 'onboarding_next'), isTrue);
    });

    Future<void> finishFromAge(WidgetTester tester) async {
      await _pickDate(tester, find.text(en.onboardingBirthDateHint));
      await _tapNext(tester);
      await _pickDate(tester, find.text(en.onboardingPickDateHint));
      await tester.tap(find.byKey(const Key('onboarding_next')));
      await tester.pumpAndSettle();
    }

    testWidgets('register payload: specific sends mode + triggers + level',
        (tester) async {
      final api = await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pump();
      await _tapNext(tester);
      // Tap out of canonical order: payload must be canonical.
      await tester.tap(find.byKey(const Key('sensitivity_trigger_essential_oils')));
      await tester.tap(find.byKey(const Key('sensitivity_trigger_fragrance')));
      await tester.pump();
      await _tapNext(tester);
      await finishFromAge(tester);

      final sent = api.lastCreate;
      expect(sent, isNotNull);
      expect(sent!['sensitivity_mode'], 'specific');
      expect(sent['sensitivity_triggers'], ['fragrance', 'essential_oils']);
      expect(sent['sensitivity_level'], 'low');
      expect(sent['skin_type'], 'oily');
    });

    for (final c in const [
      ('all', 'high'),
      ('none', 'low'),
    ]) {
      testWidgets('register payload: ${c.$1} => level ${c.$2}, no triggers',
          (tester) async {
        final api = await toSensitivityStep(tester);
        await tester.tap(find.byKey(Key('sensitivity_option_${c.$1}')));
        await tester.pump();
        await _tapNext(tester);
        await finishFromAge(tester);
        expect(api.lastCreate!['sensitivity_mode'], c.$1);
        expect(api.lastCreate!['sensitivity_triggers'], isEmpty);
        expect(api.lastCreate!['sensitivity_level'], c.$2);
      });
    }

    testWidgets(
        'Back from triggers then choosing "none" drops triggers from payload',
        (tester) async {
      final api = await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pump();
      await _tapNext(tester);
      await tester.tap(find.byKey(const Key('sensitivity_trigger_acids')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sensitivity_option_none')));
      await tester.pump();
      expect(_progressSegments(tester), 4);
      await _tapNext(tester);
      await finishFromAge(tester);
      expect(api.lastCreate!['sensitivity_mode'], 'none');
      expect(api.lastCreate!['sensitivity_triggers'], isEmpty);
    });

    testWidgets('a girl who chose in onboarding never sees the Home card',
        (tester) async {
      final api = await toSensitivityStep(tester);
      await tester.tap(find.byKey(const Key('sensitivity_option_all')));
      await tester.pump();
      await _tapNext(tester);
      await finishFromAge(tester);
      expect(api.lastCreate, isNotNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_cardKey), isTrue);
    });
  });

  // ------------------------------------------------------------- profile edit

  group('profile — sensitivity edit + summary', () {
    Future<void> openFromHost(
      WidgetTester tester,
      ProfileProvider profile,
    ) async {
      await _pumpApp(
        tester,
        profile: profile,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open_edit'),
                onPressed: () => Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const SensitivityEditScreen(),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_edit')));
      await tester.pumpAndSettle();
    }

    testWidgets('same 3 options; current choice preselected', (tester) async {
      _bigView(tester);
      final api = _FakeApi(profile: _profileMap(mode: 'none'));
      await openFromHost(tester, await _seededProfile(api));
      expect(find.text(en.sensitivityEditTitle), findsOneWidget);
      expect(find.text(en.sensitivityAllTitle), findsOneWidget);
      expect(find.text(en.sensitivityNoneTitle), findsOneWidget);
      expect(find.text(en.sensitivitySpecificTitle), findsOneWidget);
      expect(find.byType(FilterChip), findsNothing);
      expect(_enabled(tester, 'sensitivity_edit_save'), isTrue);
    });

    testWidgets('specific: chips appear, Save disabled until >= 1, then PATCH',
        (tester) async {
      _bigView(tester);
      final api = _FakeApi(profile: _profileMap(mode: 'all', level: 'high'));
      await openFromHost(tester, await _seededProfile(api));

      await tester.tap(find.byKey(const Key('sensitivity_option_specific')));
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNWidgets(5));
      expect(find.text(en.sensitivityTriggersTitle), findsOneWidget);
      expect(_enabled(tester, 'sensitivity_edit_save'), isFalse);

      await tester.tap(find.byKey(const Key('sensitivity_trigger_retinoids')));
      await tester.tap(find.byKey(const Key('sensitivity_trigger_vitamin_c')));
      await tester.pump();
      expect(_enabled(tester, 'sensitivity_edit_save'), isTrue);

      await tester.tap(find.byKey(const Key('sensitivity_edit_save')));
      await tester.pumpAndSettle();

      expect(api.lastPatch, {
        'skin_type': 'oily',
        'sensitivity_mode': 'specific',
        'sensitivity_triggers': ['vitamin_c', 'retinoids'],
        'sensitivity_level': 'low',
      });
      expect(find.byType(SensitivityEditScreen), findsNothing,
          reason: 'screen closes after a successful save');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_cardKey), isTrue);
    });

    testWidgets('existing triggers are preselected when editing',
        (tester) async {
      _bigView(tester);
      final api = _FakeApi(
        profile: _profileMap(mode: 'specific', triggers: ['acids']),
      );
      await openFromHost(tester, await _seededProfile(api));
      bool selected(String c) => tester
          .widget<FilterChip>(find.byKey(Key('sensitivity_trigger_$c')))
          .selected;
      expect(selected('acids'), isTrue);
      expect(selected('fragrance'), isFalse);
    });

    testWidgets('all => PATCH has no triggers and level high', (tester) async {
      _bigView(tester);
      final api = _FakeApi(profile: _profileMap(mode: 'none'));
      await openFromHost(tester, await _seededProfile(api));
      await tester.tap(find.byKey(const Key('sensitivity_option_all')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('sensitivity_edit_save')));
      await tester.pumpAndSettle();
      expect(api.lastPatch!['sensitivity_mode'], 'all');
      expect(api.lastPatch!['sensitivity_triggers'], isEmpty);
      expect(api.lastPatch!['sensitivity_level'], 'high');
    });

    testWidgets('ProfileScreen shows the one-line summary and opens the editor',
        (tester) async {
      // Real IO must run outside the fake-async test zone.
      final tempDir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('p55_profile_'),
      ))!;
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      PathProviderPlatform.instance = _FakePathProvider(tempDir);
      _silenceKnownNoise();
      _bigView(tester, h: 3000);

      final api = _FakeApi(
        profile: _profileMap(mode: 'specific', triggers: ['fragrance', 'acids']),
      );
      final profile = await _seededProfile(api);
      final language = LanguageProvider();
      await language.setLocale(const Locale('en'));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<LanguageProvider>.value(value: language),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => HomeSeededAuth(),
            ),
            ChangeNotifierProvider<ProfileProvider>.value(value: profile),
            ChangeNotifierProvider<ScanProvider>(create: (_) => ScanProvider()),
            ChangeNotifierProvider<AvatarProvider>(
              create: (_) => AvatarProvider(),
            ),
            ChangeNotifierProvider<PointsProvider>(
              create: (_) => _QuietPoints(),
            ),
            ChangeNotifierProvider<RoutineProvider>(
              create: (_) => RoutineProvider(),
            ),
            ChangeNotifierProvider<IrritationProvider>(
              create: (_) => HomeQuietIrritation(),
            ),
            ChangeNotifierProvider<RoutineSafetyProvider>(
              create: (_) => HomeQuietSafety(),
            ),
            ChangeNotifierProvider<ScanHistoryProvider>(
              create: (_) => HomeSeededHistory(const []),
            ),
            ChangeNotifierProvider<TreatmentCourseProvider>(
              create: (_) => HomeSeededTreatment(null),
            ),
            ChangeNotifierProvider<CareCourseProvider>(
              create: (_) => HomeSeededCare(null),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: SeraTheme.light,
            localizationsDelegates: _delegates,
            supportedLocales: const [Locale('ar'), Locale('en')],
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Sensitive to: Fragrance, Exfoliating acids'),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('profile_sensitivity_card')),
      );
      await tester.tap(find.byKey(const Key('profile_sensitivity_card')));
      await tester.pumpAndSettle();
      expect(find.byType(SensitivityEditScreen), findsOneWidget);
    });
  });

  // ------------------------------------------------------------ one-time card

  group('Home — one-time sensitivity card', () {
    Future<_FakeApi> pump(
      WidgetTester tester, {
      String? mode,
      String level = 'low',
      Map<String, Object> prefs = const {},
      String locale = 'ar',
    }) async {
      final api = _FakeApi(profile: _profileMap(mode: mode, level: level));
      final profile = await _seededProfile(api);
      await pumpHome(
        tester,
        locale: locale,
        profileProvider: profile,
        extraPrefs: prefs,
      );
      await tester.pump(const Duration(milliseconds: 300));
      return api;
    }

    final cardFinder = find.byKey(const Key('sensitivity_new_choice_card'));

    testWidgets('shown for mode == all (approved Arabic copy + buttons)',
        (tester) async {
      await pump(tester, mode: 'all', level: 'high');
      expect(cardFinder, findsOneWidget);
      expect(
        find.text(
          'في اختيار جديد لحساسية بشرتك. لو حساسة من حاجات معيّنة بس، '
          'قولي لنا إيه هي عشان نفحص منتجاتك بدقة أكتر.',
        ),
        findsOneWidget,
      );
      expect(find.text('عدّلي اختيارك'), findsOneWidget);
      expect(find.text('مش دلوقتي'), findsOneWidget);
    });

    testWidgets('legacy profile (no mode, level high) counts as all',
        (tester) async {
      await pump(tester, mode: null, level: 'high');
      expect(cardFinder, findsOneWidget);
    });

    for (final mode in ['none', 'specific']) {
      testWidgets('hidden for mode == $mode', (tester) async {
        await pump(tester, mode: mode);
        expect(cardFinder, findsNothing);
      });
    }

    testWidgets('«مش دلوقتي» dismisses and persists', (tester) async {
      await pump(tester, mode: 'all', level: 'high');
      await tester.ensureVisible(find.byKey(const Key('sensitivity_card_later')));
      await tester.tap(find.byKey(const Key('sensitivity_card_later')));
      await tester.pumpAndSettle();
      expect(cardFinder, findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_cardKey), isTrue);
    });

    testWidgets('stays hidden on the next launch once dismissed',
        (tester) async {
      await pump(tester, mode: 'all', level: 'high', prefs: {_cardKey: true});
      expect(cardFinder, findsNothing);
    });

    testWidgets('«عدّلي اختيارك» opens the editor; saving hides the card',
        (tester) async {
      final api = await pump(tester, mode: 'all', level: 'high');
      await tester.ensureVisible(find.byKey(const Key('sensitivity_card_edit')));
      await tester.tap(find.byKey(const Key('sensitivity_card_edit')));
      await tester.pumpAndSettle();
      expect(find.byType(SensitivityEditScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('sensitivity_option_none')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('sensitivity_edit_save')));
      await tester.pumpAndSettle();

      expect(api.lastPatch!['sensitivity_mode'], 'none');
      expect(find.byType(SensitivityEditScreen), findsNothing);
      expect(cardFinder, findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_cardKey), isTrue);
    });

    testWidgets('saving "all" again still hides the card (choice was made)',
        (tester) async {
      await pump(tester, mode: 'all', level: 'high');
      await tester.ensureVisible(find.byKey(const Key('sensitivity_card_edit')));
      await tester.tap(find.byKey(const Key('sensitivity_card_edit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sensitivity_edit_save')));
      await tester.pumpAndSettle();
      expect(cardFinder, findsNothing);
    });
  });

  // ---------------------------------------------------------- scan report rows

  group('scan report — personal trigger rows', () {
    Widget host(ScanAnalysisResult r, Locale locale) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ],
          child: MaterialApp(
            locale: locale,
            theme: SeraTheme.light,
            localizationsDelegates: _delegates,
            supportedLocales: const [Locale('ar'), Locale('en')],
            home: Scaffold(body: ScanReportBody(result: r)),
          ),
        );

    ScanAnalysisResult result({
      List<HarmfulIngredient> harmful = const [],
      List<PersonalTriggerMatch> matches = const [],
    }) =>
        ScanAnalysisResult(
          scanId: 5,
          compatibilityScore: 0.8,
          safetyScore: 9,
          skinTypeCompatibility: true,
          harmfulIngredients: harmful,
          medicalVerdict: '',
          recommendedAlternatives: const [],
          fromCache: false,
          personalTriggerMatches: matches,
        );

    testWidgets('match only (not in harmful list): avoid card + red verdict',
        (tester) async {
      _bigView(tester, h: 3000);
      await tester.pumpWidget(host(
        result(matches: const [
          PersonalTriggerMatch(code: 'fragrance', ingredient: 'Parfum'),
        ]),
        const Locale('en'),
      ));
      await tester.pump();
      expect(find.byKey(const Key('scan_avoid_card')), findsOneWidget);
      expect(
        find.text('Contains Parfum — you told us it bothers your skin.'),
        findsOneWidget,
      );
      expect(find.text(en.scanVerdictUnsafe), findsOneWidget);
      expect(find.text(en.scanVerdictSafe), findsNothing);
    });

    testWidgets('match also in harmful list: one row, personal wording (AR)',
        (tester) async {
      _bigView(tester, h: 3000);
      await tester.pumpWidget(host(
        result(
          harmful: const [
            HarmfulIngredient(name: 'Parfum', reason: 'fragrance can irritate'),
          ],
          matches: const [
            PersonalTriggerMatch(code: 'fragrance', ingredient: 'Parfum'),
          ],
        ),
        const Locale('ar'),
      ));
      await tester.pump();
      expect(find.byKey(const Key('scan_personal_trigger_row')), findsOneWidget);
      expect(
        find.text('فيه Parfum — إنتي حددتي إنه بيضايق بشرتك.'),
        findsOneWidget,
      );
      expect(find.text('fragrance can irritate'), findsNothing);
    });

    testWidgets('harmful item that is not a match keeps its own reason',
        (tester) async {
      _bigView(tester, h: 3000);
      await tester.pumpWidget(host(
        result(
          harmful: const [
            HarmfulIngredient(name: 'Mercury', reason: 'restricted substance'),
          ],
          matches: const [
            PersonalTriggerMatch(code: 'acids', ingredient: 'Glycolic Acid'),
          ],
        ),
        const Locale('en'),
      ));
      await tester.pump();
      expect(find.text('restricted substance'), findsOneWidget);
      expect(
        find.text('Contains Glycolic Acid — you told us it bothers your skin.'),
        findsOneWidget,
      );
    });

    testWidgets('no matches and nothing harmful: no personal rows, passes',
        (tester) async {
      _bigView(tester, h: 3000);
      await tester.pumpWidget(host(result(), const Locale('en')));
      await tester.pump();
      expect(find.byKey(const Key('scan_personal_trigger_row')), findsNothing);
      expect(find.text(en.scanVerdictSafe), findsOneWidget);
    });
  });
}
