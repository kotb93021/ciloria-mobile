import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/services/notification_service.dart';
import 'data/routine_checklist_storage.dart';
import 'l10n/app_localizations.dart';
import 'providers/auth_provider.dart';
import 'providers/avatar_provider.dart';
import 'providers/irritation_provider.dart';
import 'providers/language_provider.dart';
import 'providers/points_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/routine_provider.dart';
import 'providers/routine_safety_provider.dart';
import 'providers/scan_history_provider.dart';
import 'providers/scan_provider.dart';
import 'providers/care_course_provider.dart';
import 'providers/treatment_course_provider.dart';
import 'ui/screens/reset_password_screen.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/theme.dart';
import 'utils/app_languages.dart';
import 'utils/country_locale.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Drop checklist day-keys older than 90 days so prefs don't grow forever.
  await RoutineChecklistStorage.pruneOlderThan();

  final authProvider = AuthProvider();
  await authProvider.initialize();

  final languageProvider = LanguageProvider();
  await languageProvider.initialize();

  await NotificationService.instance.initialize();

  final profileProvider = ProfileProvider();
  final routineProvider = RoutineProvider();
  final scanProvider = ScanProvider();
  final scanHistoryProvider = ScanHistoryProvider();
  final treatmentCourseProvider = TreatmentCourseProvider();
  await treatmentCourseProvider.load(authProvider.userId);
  final careCourseProvider = CareCourseProvider();
  await careCourseProvider.load(
    authProvider.userId,
    token: authProvider.token,
    languageCode: languageProvider.locale.languageCode,
    countryCode: authProvider.countryCode,
  );
  final irritationProvider = IrritationProvider();
  await irritationProvider.load(authProvider.userId);
  final routineSafetyProvider = RoutineSafetyProvider();
  await routineSafetyProvider.bindUser(authProvider.userId);
  final pointsProvider = PointsProvider();
  final avatarProvider = AvatarProvider();
  await avatarProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<LanguageProvider>.value(value: languageProvider),
        ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
        ChangeNotifierProvider<RoutineProvider>.value(value: routineProvider),
        ChangeNotifierProvider<ScanProvider>.value(value: scanProvider),
        ChangeNotifierProvider<ScanHistoryProvider>.value(
          value: scanHistoryProvider,
        ),
        ChangeNotifierProvider<TreatmentCourseProvider>.value(
          value: treatmentCourseProvider,
        ),
        ChangeNotifierProvider<CareCourseProvider>.value(
          value: careCourseProvider,
        ),
        ChangeNotifierProvider<IrritationProvider>.value(
          value: irritationProvider,
        ),
        ChangeNotifierProvider<RoutineSafetyProvider>.value(
          value: routineSafetyProvider,
        ),
        ChangeNotifierProvider<PointsProvider>.value(value: pointsProvider),
        ChangeNotifierProvider<AvatarProvider>.value(value: avatarProvider),
      ],
      child: const SeraApp(),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final country = await CountryLocale.detectCountryCode();
    await NotificationService.instance.bootstrap(
      languageCode: languageProvider.locale.languageCode,
      countryCode: country,
      firstName: authProvider.displayFirstName,
    );
  });
}

class SeraApp extends StatefulWidget {
  const SeraApp({super.key});

  @override
  State<SeraApp> createState() => _SeraAppState();
}

class _SeraAppState extends State<SeraApp> {
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    final appLinks = AppLinks();
    try {
      final initial = await appLinks.getInitialLink();
      if (initial != null) {
        _handleUri(initial);
      }
    } catch (_) {}
    _linkSub = appLinks.uriLinkStream.listen(_handleUri, onError: (_) {});
  }

  void _handleUri(Uri uri) {
    final isReset = (uri.scheme == 'ciloria' && uri.host == 'reset-password') ||
        uri.path.contains('reset-password');
    if (!isReset) {
      return;
    }
    final token = uri.queryParameters['token']?.trim() ?? '';
    if (token.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = appNavigatorKey.currentState;
      if (nav == null) {
        return;
      }
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => ResetPasswordScreen(token: token),
        ),
      );
    });
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Ciloria',
      debugShowCheckedModeBanner: false,
      theme: SeraTheme.light,
      locale: language.locale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: language.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
