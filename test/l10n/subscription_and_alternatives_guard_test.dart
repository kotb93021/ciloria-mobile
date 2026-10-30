// PROMPT 31D — EN currency Latin codes + no product-"alternatives" claims in l10n.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/subscription_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/utils/subscription_pricing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('English formatAmount uses Latin currency codes only', () {
    const egypt = SubscriptionPricing(
      region: PricingRegion.egypt,
      currencyCode: 'EGP',
      standardOriginalMonthly: 199.99,
      standardMonthly: 99.99,
      vipOriginalMonthly: 299.99,
      vipMonthly: 199.99,
    );
    final en = egypt.formatAmount(99.99, isArabic: false);
    expect(en, contains('EGP'));
    expect(_arabic.hasMatch(en), isFalse);
    expect(en.toLowerCase(), isNot(contains('جنيه')));

    const aed = SubscriptionPricing(
      region: PricingRegion.uae,
      currencyCode: 'AED',
      standardOriginalMonthly: 29.99,
      standardMonthly: 19.99,
      vipOriginalMonthly: 39.99,
      vipMonthly: 29.99,
    );
    expect(aed.formatAmount(19.99, isArabic: false), startsWith('AED'));
    expect(
      aed.standardPrice(yearly: false, isArabic: false),
      contains('AED'),
    );
  });

  test('subscription_pricing.dart has no Arabic-script literals', () {
    final src = File('lib/utils/subscription_pricing.dart').readAsStringSync();
    expect(_arabic.hasMatch(src), isFalse);
  });

  test('user-facing l10n has no product alternatives / بدائل claims', () {
    final src = File('lib/l10n/app_localizations.dart').readAsStringSync();
    final banned = <RegExp>[
      RegExp(r'\balternatives\b', caseSensitive: false),
      RegExp(r'\bsmart alternatives\b', caseSensitive: false),
      RegExp(r'بدائل'),
      // Chat chip / shopping claims that the app suggests a replacement product.
      RegExp(r'gentler alternative', caseSensitive: false),
      RegExp(r'بديل ألطف'),
    ];
    final hits = <String>[];
    final lines = src.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      // Medical "not a substitute for a doctor" is allowed (بديل لزيارة / بديلاً عن).
      if (line.contains('بديل لزيارة') ||
          line.contains('بديلاً عن') ||
          line.contains('بديل لرأي')) {
        continue;
      }
      // Legacy getter *names* that alias to guidance are OK if the string
      // body itself doesn't claim alternatives.
      for (final re in banned) {
        if (re.hasMatch(line)) {
          hits.add('${i + 1}: ${line.trim()}');
        }
      }
    }
    expect(hits, isEmpty, reason: hits.take(20).join('\n'));
  });

  testWidgets('EN subscription screen prices have no Arabic currency names',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(create: (_) => AuthProvider()),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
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
            home: const SubscriptionScreen(),
          ),
        ),
      ),
    );
    // Allow async pricing resolve.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final texts = tester.widgetList<Text>(find.byType(Text));
    for (final t in texts) {
      final data = t.data ?? t.textSpan?.toPlainText() ?? '';
      expect(
        _arabic.hasMatch(data),
        isFalse,
        reason: 'Arabic leaked on EN subscription: $data',
      );
      expect(
        data.contains('جنيه') ||
            data.contains('درهم') ||
            data.contains('ريال'),
        isFalse,
        reason: data,
      );
    }
  });
}
