// PROMPT 40.5 — Profile header shows NAME + local avatar sheet (fakes).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nadara_mobile/data/local_avatar_store.dart';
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
import 'package:nadara_mobile/ui/screens/home_screen.dart';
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

class _SeededAuth extends AuthProvider {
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

File _writeTinyJpeg(Directory dir, {String name = 'source.jpg'}) {
  final image = img.Image(width: 64, height: 48);
  img.fill(image, color: img.ColorRgb8(200, 120, 140));
  final bytes = Uint8List.fromList(img.encodeJpg(image, quality: 90));
  final file = File('${dir.path}${Platform.pathSeparator}$name');
  file.writeAsBytesSync(bytes);
  return file;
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

Widget _app({required Widget home, required AvatarProvider avatar}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
      ChangeNotifierProvider<AuthProvider>(create: (_) => _SeededAuth()),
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
    tempDir = await Directory.systemTemp.createTemp('avatar_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('local avatar store saves square jpeg under documents', () async {
    final source = _writeTinyJpeg(tempDir);
    final store = LocalAvatarStore();
    final saved = await store.saveFromPath(source.path);
    expect(saved.path, endsWith('profile_avatar.jpg'));
    expect(await saved.exists(), isTrue);

    final loaded = await store.load();
    expect(loaded?.path, saved.path);

    await store.remove();
    expect(await saved.exists(), isFalse);
  });

  test('avatar provider remove clears local file flag', () async {
    final avatar = AvatarProvider();
    final planted = _writeTinyJpeg(tempDir, name: 'profile_avatar.jpg');
    avatar.debugSetFile(planted);
    expect(avatar.hasAvatar, isTrue);
    expect(avatar.avatarPath, isNotNull);
    await avatar.remove();
    expect(avatar.hasAvatar, isFalse);
    expect(avatar.avatarPath, isNull);
  });

  testWidgets('profile header shows name not email as title', (tester) async {
    _silenceKnownNoise();
    final avatar = AvatarProvider();
    await tester.pumpWidget(_app(home: const ProfileScreen(), avatar: avatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final nameText =
        tester.widget<Text>(find.byKey(const Key('profile_header_name')));
    expect(nameText.data, 'Sara');
    expect(nameText.data, isNot('sara@example.com'));
    expect(find.byKey(const Key('profile_header_tap')), findsOneWidget);
  });

  test('profile avatar sheet actions exist in Profile source + l10n', () {
    final l10n = AppLocalizations(const Locale('en'));
    final l10nAr = AppLocalizations(const Locale('ar'));

    expect(l10n.profileAvatarTakePhoto, 'Take photo');
    expect(l10n.profileAvatarChooseGallery, 'Choose from gallery');
    expect(l10n.profileAvatarRemove, 'Remove photo');
    expect(l10nAr.profileAvatarTakePhoto, isNotEmpty);
    expect(l10nAr.profileAvatarChooseGallery, isNotEmpty);
    expect(l10nAr.profileAvatarRemove, isNotEmpty);

    final src = File('lib/ui/screens/profile_screen.dart').readAsStringSync();
    expect(src.contains("Key('avatar_take_photo')"), isTrue);
    expect(src.contains("Key('avatar_choose_gallery')"), isTrue);
    expect(src.contains("Key('avatar_remove_photo')"), isTrue);
    expect(src.contains("Key('profile_header_tap')"), isTrue);
    expect(src.contains('pickFromCamera'), isTrue);
    expect(src.contains('pickFromGallery'), isTrue);
    expect(src.contains('profileAvatarTakePhoto'), isTrue);
    expect(src.contains('showModalBottomSheet'), isTrue);
  });

  testWidgets('home greeting shows avatar slot', (tester) async {
    _silenceKnownNoise();
    final avatar = AvatarProvider();
    await tester.pumpWidget(_app(home: const HomeScreen(), avatar: avatar));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.byKey(const Key('home_greeting_avatar')), findsOneWidget);
    expect(find.textContaining('Sara'), findsWidgets);
  });
}
