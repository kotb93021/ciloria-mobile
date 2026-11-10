// PROMPT 40.1 — camera skin-type removed; 4-item home bar; quiz only from 2 places.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/home_quick_actions.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('skin-type camera screen file is gone', () {
    final scan = File('lib/ui/screens/skin_type_scan_screen.dart');
    expect(scan.existsSync(), isFalse);
  });

  test('Discover your skin type CTA copy is gone from l10n source', () {
    final src = File('lib/l10n/app_localizations.dart').readAsStringSync();
    expect(src.contains('Discover your skin type'), isFalse);
    expect(src.contains('skinTypeProfileCta'), isFalse);
    expect(src.contains('homeQuickSkinLabel'), isFalse);
  });

  testWidgets('home quick actions are exactly 4 labeled items at 320px',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 640)),
        child: ChangeNotifierProvider(
          create: (_) => ProfileProvider(),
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
            home: Scaffold(
              body: HomeQuickActionsBar(
                onScan: () {},
                onFaceScan: () {},
                onChat: () {},
                onProfile: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final en = AppLocalizations(const Locale('en'));
    expect(find.byType(HomeQuickAction), findsNWidgets(4));
    for (final label in [
      en.homeQuickScanLabel,
      en.homeQuickFaceLabel,
      en.homeQuickChatLabel,
      en.homeQuickProfileLabel,
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byIcon(Icons.water_drop_outlined), findsNothing);
  });
}
