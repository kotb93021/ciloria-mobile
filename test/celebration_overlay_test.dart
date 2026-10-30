import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/celebration_overlay.dart';
import 'package:nadara_mobile/ui/widgets/skin_comfort_prompt.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  required Widget home,
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 740),
        disableAnimations: disableAnimations,
      ),
      child: MaterialApp(
        theme: SeraTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: home,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('comfortable answer shows celebration; irritated does not',
      (tester) async {
    await _pumpApp(
      tester,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: FilledButton(
              key: const ValueKey('open_comfort'),
              onPressed: () => showSkinComfortPrompt(context),
              child: const Text('Open'),
            ),
          );
        },
      ),
    );

    expect(find.byKey(const ValueKey('open_comfort')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('open_comfort')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Comfortable'));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CelebrationOverlay), findsNothing);

    await tester.tap(find.byKey(const ValueKey('open_comfort')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('irritated'));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsNothing);
  });

  testWidgets('celebration gone within 2s', (tester) async {
    await _pumpApp(
      tester,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: FilledButton(
              key: const ValueKey('play'),
              onPressed: () {
                insertCelebrationOverlay(
                  context,
                  duration: const Duration(milliseconds: 1500),
                  playHaptic: false,
                );
              },
              child: const Text('Play'),
            ),
          );
        },
      ),
    );
    await tester.tap(find.byKey(const ValueKey('play')));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1999));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CelebrationOverlay), findsNothing);
  });

  testWidgets('taps pass through while celebration plays', (tester) async {
    var tapped = false;
    await _pumpApp(
      tester,
      home: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('under'),
                behavior: HitTestBehavior.opaque,
                onTap: () => tapped = true,
                child: const ColoredBox(color: Colors.white),
              ),
            ),
            const CelebrationOverlay(
              duration: Duration(milliseconds: 1500),
              playHaptic: false,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('under')));
    expect(tapped, isTrue);
  });

  testWidgets('reduce-motion uses glow/check without particles', (tester) async {
    await _pumpApp(
      tester,
      disableAnimations: true,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: FilledButton(
              key: const ValueKey('play_rm'),
              onPressed: () {
                insertCelebrationOverlay(
                  context,
                  duration: const Duration(milliseconds: 1500),
                  playHaptic: false,
                );
              },
              child: const Text('Play'),
            ),
          );
        },
      ),
    );
    await tester.tap(find.byKey(const ValueKey('play_rm')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('celebration_reduce_motion')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('celebration_particles')), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CelebrationOverlay), findsNothing);
  });

  testWidgets('subscription-style overlay builds with confetti package',
      (tester) async {
    await _pumpApp(
      tester,
      home: Scaffold(
        body: CelebrationOverlay.subscription(
          key: const ValueKey('sub_cele'),
          onCompleted: () {},
        ),
      ),
    );
    expect(find.byType(CelebrationOverlay), findsOneWidget);
    expect(find.byKey(const ValueKey('celebration_confetti')), findsOneWidget);
  });

  testWidgets('leaving dispose cancels timers (no hang)', (tester) async {
    await _pumpApp(
      tester,
      home: const Scaffold(
        body: CelebrationOverlay(
          duration: Duration(seconds: 2),
          playHaptic: false,
        ),
      ),
    );
    expect(find.byType(CelebrationOverlay), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  test('comfort duration is clamped to 2s', () {
    expect(
      CelebrationOverlay.clampDuration(const Duration(seconds: 5)),
      const Duration(seconds: 2),
    );
    expect(
      CelebrationOverlay.clampDuration(const Duration(milliseconds: 1500)),
      const Duration(milliseconds: 1500),
    );
  });
}
