// PROMPT 40.2 — Profile language: one globe row + available-only sheet.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/profile_language_row.dart';
import 'package:nadara_mobile/utils/app_languages.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'app_locale_code': 'en',
      'language_chosen': true,
    });
  });

  test('available languages registry is ar+en only today', () {
    final codes = availableAppLanguages.map((l) => l.code).toList();
    expect(codes, ['ar', 'en']);
    expect(kAppLanguages.where((l) => !l.isAvailable), isNotEmpty);
  });

  testWidgets('profile language row shows current name and available-only sheet',
      (tester) async {
    final lang = LanguageProvider();
    await lang.setEnglish();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>.value(value: lang),
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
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
          home: const Scaffold(body: ProfileLanguageRow()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.language_rounded), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    // No full multi-language list embedded on the profile page.
    expect(find.text('Français'), findsNothing);
    expect(find.textContaining('Coming soon'), findsNothing);

    await tester.tap(find.byType(ProfileLanguageRow));
    await tester.pumpAndSettle();

    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsWidgets);
    expect(find.text('Français'), findsNothing);
    expect(find.textContaining('Coming soon'), findsNothing);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(lang.locale.languageCode, 'ar');
  });
}
