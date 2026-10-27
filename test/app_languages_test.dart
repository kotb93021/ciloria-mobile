import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/language_list.dart';
import 'package:nadara_mobile/utils/app_languages.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('registry', () {
    test('order and availability', () {
      expect(
        kAppLanguages.map((l) => l.code).toList(),
        ['ar', 'en', 'fr', 'es', 'de', 'pt', 'tr', 'it', 'ru', 'id'],
      );
      expect(kAppLanguages[0].nativeName, 'العربية');
      expect(kAppLanguages[1].nativeName, 'English');
      expect(kAppLanguages[2].nativeName, 'Français');
      for (final lang in kAppLanguages) {
        if (lang.code == 'ar' || lang.code == 'en') {
          expect(lang.isAvailable, isTrue, reason: lang.code);
        } else {
          expect(lang.isAvailable, isFalse, reason: lang.code);
        }
      }
      expect(kAppLanguages[0].textDirection, TextDirection.rtl);
      expect(kAppLanguages[1].textDirection, TextDirection.ltr);
    });

    test('preselect supported vs unsupported → English', () {
      expect(preselectAppLanguage('ar').code, 'ar');
      expect(preselectAppLanguage('en').code, 'en');
      expect(preselectAppLanguage('fr').code, 'en');
      expect(preselectAppLanguage('xx').code, 'en');
      expect(preselectAppLanguage(null).code, 'en');
    });

    test('preselect uses Arabic-speaking country when UI language is not ar', () {
      expect(preselectAppLanguage('ar', deviceCountryCode: 'US').code, 'ar');
      expect(preselectAppLanguage('en', deviceCountryCode: 'EG').code, 'ar');
      expect(preselectAppLanguage('en', deviceCountryCode: 'SA').code, 'ar');
      expect(preselectAppLanguage('en', deviceCountryCode: 'US').code, 'en');
      expect(preselectAppLanguage('fr', deviceCountryCode: 'FR').code, 'en');
      expect(preselectAppLanguage('fr', deviceCountryCode: 'EG').code, 'ar');
      // Missing region → languageCode only.
      expect(preselectAppLanguage('en', deviceCountryCode: null).code, 'en');
      expect(preselectAppLanguage('en', deviceCountryCode: '').code, 'en');
      expect(preselectAppLanguage('ar', deviceCountryCode: null).code, 'ar');
      expect(kArabicSpeakingCountryCodes.contains('EG'), isTrue);
      expect(kArabicSpeakingCountryCodes.contains('US'), isFalse);
    });
  });

  group('LanguageProvider once-only flag', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('completeLanguageChoice sets languageChosen', () async {
      final provider = LanguageProvider();
      await provider.initialize();
      expect(provider.languageChosen, isFalse);

      await provider.completeLanguageChoice(appLanguageByCode('ar')!);
      expect(provider.languageChosen, isTrue);
      expect(provider.locale.languageCode, 'ar');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('language_chosen'), isTrue);
      expect(prefs.getString('app_locale_code'), 'ar');
    });

    test('existing app_locale_code migrates to languageChosen', () async {
      SharedPreferences.setMockInitialValues({'app_locale_code': 'en'});
      final provider = LanguageProvider();
      await provider.initialize();
      expect(provider.languageChosen, isTrue);
      expect(provider.locale.languageCode, 'en');
    });

    test('rejects unavailable language', () async {
      final provider = LanguageProvider();
      await provider.initialize();
      await provider.setEnglish();
      await provider.setAppLanguage(appLanguageByCode('fr')!);
      expect(provider.locale.languageCode, 'en');
    });
  });

  group('widgets', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
      return MediaQuery(
        data: const MediaQueryData(size: Size(390, 800)),
        child: MaterialApp(
          locale: locale,
          theme: SeraTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: supportedAppLocales,
          home: ChangeNotifierProvider(
            create: (_) => LanguageProvider(),
            child: Scaffold(body: child),
          ),
        ),
      );
    }

    testWidgets('RTL↔LTR switches with Directionality via provider',
        (tester) async {
      late LanguageProvider provider;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 800)),
          child: ChangeNotifierProvider(
            create: (_) {
              provider = LanguageProvider();
              return provider;
            },
            child: Builder(
              builder: (context) {
                final language = context.watch<LanguageProvider>();
                return MaterialApp(
                  locale: language.locale,
                  theme: SeraTheme.light,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: supportedAppLocales,
                  builder: (context, child) => Directionality(
                    textDirection: language.textDirection,
                    child: child!,
                  ),
                  home: const Scaffold(
                    body: Text('hello', key: Key('body')),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await provider.initialize();
      await tester.pumpAndSettle();

      await provider.setEnglish();
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byKey(const Key('body')))),
        TextDirection.ltr,
      );

      await provider.setArabic();
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byKey(const Key('body')))),
        TextDirection.rtl,
      );
    });

    testWidgets('unavailable tap shows message and does not select',
        (tester) async {
      var selected = 'en';
      await tester.pumpWidget(
        wrap(
          LanguageList(
            selectedCode: selected,
            onSelectAvailable: (lang) => selected = lang.code,
            onTapUnavailable: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Français row — find by native name.
      await tester.tap(find.text('Français'));
      await tester.pump();
      expect(selected, 'en');

      // With snackbar helper wired:
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => LanguageList(
              selectedCode: 'en',
              onSelectAvailable: (_) {},
              onTapUnavailable: (_) => showLanguageComingSoonMessage(context),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Français'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('soon'), findsWidgets);
    });
  });
}
