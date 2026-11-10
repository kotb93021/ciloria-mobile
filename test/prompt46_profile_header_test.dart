// PROMPT 46 D1 — Profile header shows name + avatar only (no email).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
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
import 'package:nadara_mobile/ui/screens/profile_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _NamedAuth extends AuthProvider {
  @override
  String? get token => 'test-token';
  @override
  String? get userId => '42';
  @override
  String? get email => 'sara@example.com';
  @override
  String? get fullName => 'Sara Nadara';
  @override
  bool get isAuthenticated => true;
  @override
  bool get emailVerified => true;
  @override
  bool get isInitialized => true;
  @override
  String get displayFirstName => 'Sara';
}

class _NamelessAuth extends AuthProvider {
  @override
  String? get token => 'test-token';
  @override
  String? get userId => '42';
  @override
  String? get email => 'sara@example.com';
  @override
  String? get fullName => null;
  @override
  bool get isAuthenticated => true;
  @override
  bool get emailVerified => true;
  @override
  bool get isInitialized => true;
  @override
  String get displayFirstName => 'sara'; // email local-part — must NOT be used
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

Widget _app({
  required AuthProvider auth,
  required AvatarProvider avatar,
  Locale locale = const Locale('en'),
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
      ChangeNotifierProvider<ScanProvider>(create: (_) => ScanProvider()),
      ChangeNotifierProvider<AvatarProvider>.value(value: avatar),
      ChangeNotifierProvider<PointsProvider>(create: (_) => _QuietPoints()),
      ChangeNotifierProvider<RoutineProvider>(create: (_) => RoutineProvider()),
      ChangeNotifierProvider<IrritationProvider>(create: (_) => _QuietIrritation()),
      ChangeNotifierProvider<RoutineSafetyProvider>(create: (_) => _QuietSafety()),
      ChangeNotifierProvider<ScanHistoryProvider>(create: (_) => _QuietHistory()),
      ChangeNotifierProvider<TreatmentCourseProvider>(
        create: (_) => _QuietTreatment(),
      ),
      ChangeNotifierProvider<CareCourseProvider>(create: (_) => _QuietCare()),
    ],
    child: MaterialApp(
      locale: locale,
      theme: SeraTheme.light,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: const ProfileScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'home_showcase_seen_v2': true,
      'app_locale_code': 'en',
      'language_chosen': true,
    });
    tempDir = await Directory.systemTemp.createTemp('p46_profile_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('profileHeaderFallback l10n is neutral (not email / Ciloria member)', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.profileHeaderFallback, 'Your profile');
    expect(ar.profileHeaderFallback, 'ملفك الشخصي');
    expect(en.profileHeaderFallback, isNot(en.profileDefaultUser));
    expect(en.profileHeaderFallback.toLowerCase(), isNot(contains('ciloria')));
    expect(en.profileHeaderFallback, isNot(contains('@')));
  });

  test('profile header source no longer references email detail key', () {
    final src = File('lib/ui/screens/profile_screen.dart').readAsStringSync();
    expect(src.contains('profile_header_email_detail'), isFalse);
    expect(src.contains('profileHeaderFallback'), isTrue);
  });

  testWidgets('header shows display name and no email row', (tester) async {
    _silenceKnownNoise();
    final avatar = AvatarProvider();
    await tester.pumpWidget(_app(auth: _NamedAuth(), avatar: avatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final nameText =
        tester.widget<Text>(find.byKey(const Key('profile_header_name')));
    expect(nameText.data, 'Sara');
    expect(find.byKey(const Key('profile_header_email_detail')), findsNothing);
    expect(find.text('sara@example.com'), findsNothing);
    expect(find.byKey(const Key('profile_header_tap')), findsOneWidget);
  });

  testWidgets('header uses profileHeaderFallback when no name', (tester) async {
    _silenceKnownNoise();
    final avatar = AvatarProvider();
    final en = AppLocalizations(const Locale('en'));
    await tester.pumpWidget(_app(auth: _NamelessAuth(), avatar: avatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final nameText =
        tester.widget<Text>(find.byKey(const Key('profile_header_name')));
    expect(nameText.data, en.profileHeaderFallback);
    expect(nameText.data, isNot('sara'));
    expect(nameText.data, isNot('sara@example.com'));
    expect(nameText.data, isNot(en.profileDefaultUser));
    expect(find.byKey(const Key('profile_header_email_detail')), findsNothing);
  });

  testWidgets('tapping header opens avatar sheet', (tester) async {
    _silenceKnownNoise();
    final avatar = AvatarProvider();
    await tester.pumpWidget(_app(auth: _NamedAuth(), avatar: avatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    await tester.tap(find.byKey(const Key('profile_header_tap')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('avatar_take_photo')), findsOneWidget);
    expect(find.byKey(const Key('avatar_choose_gallery')), findsOneWidget);
  });
}
