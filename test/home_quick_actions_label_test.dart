// PROMPT 33 — always-visible labels under home quick-action icons.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/home_quick_actions.dart';
import 'package:provider/provider.dart';

Widget _wrap({
  required Widget child,
  required Size size,
  required double textScale,
  required Locale locale,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
    child: ChangeNotifierProvider(
      create: (_) => ProfileProvider(),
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
        home: Scaffold(
          backgroundColor: SeraColors.offWhite,
          body: SafeArea(child: child),
        ),
      ),
    ),
  );
}

Future<void> _expectNoOverflow(WidgetTester tester) async {
  final exceptions = <Object>[];
  final old = FlutterError.onError;
  FlutterError.onError = (details) {
    exceptions.add(details.exception);
    old?.call(details);
  };
  await tester.pumpAndSettle();
  FlutterError.onError = old;
  final overflows = exceptions.where(
    (e) => e.toString().contains('overflowed') || e.toString().contains('OVERFLOW'),
  );
  expect(overflows, isEmpty, reason: overflows.join('\n'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final cases = <(Size, double, Locale)>[
    (const Size(320, 640), 1.0, const Locale('en')),
    (const Size(320, 640), 1.3, const Locale('en')),
    (const Size(320, 640), 1.0, const Locale('ar')),
    (const Size(320, 640), 1.3, const Locale('ar')),
    (const Size(400, 800), 1.0, const Locale('en')),
    (const Size(400, 800), 1.3, const Locale('en')),
    (const Size(400, 800), 1.0, const Locale('ar')),
    (const Size(400, 800), 1.3, const Locale('ar')),
  ];

  for (final (size, scale, locale) in cases) {
    testWidgets(
      'labels visible ${size.width.toInt()}x${size.height.toInt()} '
      'scale=$scale ${locale.languageCode}',
      (tester) async {
        final tapped = <String>[];
        await tester.pumpWidget(
          _wrap(
            size: size,
            textScale: scale,
            locale: locale,
            child: HomeQuickActionsBar(
              onScan: () => tapped.add('scan'),
              onFaceScan: () => tapped.add('face'),
              onSkinType: () => tapped.add('skin'),
              onChat: () => tapped.add('chat'),
              onProfile: () => tapped.add('profile'),
            ),
          ),
        );
        await _expectNoOverflow(tester);

        final l10n = AppLocalizations(locale);
        for (final label in [
          l10n.homeQuickScanLabel,
          l10n.homeQuickFaceLabel,
          l10n.homeQuickSkinLabel,
          l10n.homeQuickChatLabel,
          l10n.homeQuickProfileLabel,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }

        // One semantics label per action (not duplicated by icon).
        final handle = tester.ensureSemantics();
        expect(
          find.bySemanticsLabel(l10n.homeQuickScanLabel),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.homeQuickChatLabel),
          findsOneWidget,
        );
        handle.dispose();

        await tester.tap(find.text(l10n.homeQuickScanLabel));
        await tester.pump();
        expect(tapped, ['scan']);

        await tester.tap(find.text(l10n.homeQuickProfileLabel));
        await tester.pump();
        expect(tapped, ['scan', 'profile']);
      },
    );
  }

  testWidgets('no Tooltip widgets on quick actions', (tester) async {
    await tester.pumpWidget(
      _wrap(
        size: const Size(320, 640),
        textScale: 1.0,
        locale: const Locale('en'),
        child: HomeQuickActionsBar(
          onScan: () {},
          onFaceScan: () {},
          onSkinType: () {},
          onChat: () {},
          onProfile: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Tooltip), findsNothing);
  });

  test('short labels meet length targets', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    for (final label in [
      en.homeQuickScanLabel,
      en.homeQuickFaceLabel,
      en.homeQuickSkinLabel,
      en.homeQuickChatLabel,
      en.homeQuickProfileLabel,
    ]) {
      expect(label.length, lessThanOrEqualTo(14), reason: label);
    }
    for (final label in [
      ar.homeQuickScanLabel,
      ar.homeQuickFaceLabel,
      ar.homeQuickSkinLabel,
      ar.homeQuickChatLabel,
      ar.homeQuickProfileLabel,
    ]) {
      expect(label.length, lessThanOrEqualTo(12), reason: label);
    }
  });
}
