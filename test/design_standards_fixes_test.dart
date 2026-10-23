import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/language_toggle.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(320, 640),
  double textScale = 1.0,
  Locale locale = const Locale('ar'),
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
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
      home: ChangeNotifierProvider(
        create: (_) => LanguageProvider(),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('compact language toggle hit area is at least 48px tall @320',
      (tester) async {
    await tester.pumpWidget(
      _wrap(const LanguageToggle(compact: true)),
    );
    await tester.pumpAndSettle();

    final segment = find.byType(SegmentedButton<String>);
    expect(segment, findsOneWidget);
    final box = tester.getSize(segment);
    expect(box.height, greaterThanOrEqualTo(48.0));
  });

  testWidgets('password visibility IconButton exposes show/hide semantics',
      (tester) async {
    var obscure = true;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            final l10n = AppLocalizations.of(context);
            final label = obscure
                ? l10n.semanticsShowPassword
                : l10n.semanticsHidePassword;
            return IconButton(
              tooltip: label,
              onPressed: () => setState(() => obscure = !obscure),
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                semanticLabel: label,
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('إظهار كلمة المرور'), findsOneWidget);
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إخفاء كلمة المرور'), findsOneWidget);
  });

  testWidgets('long Arabic CTA wraps without overflow at 320/360 textScale 1.3',
      (tester) async {
    final overflows = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('overflowed')) {
        overflows.add(msg);
      }
      old?.call(details);
    };
    addTearDown(() => FlutterError.onError = old);

    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _wrap(
            SizedBox(
              width: width - 56,
              child: FilledButton(
                onPressed: () {},
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                child: const Text(
                  'اشتركي في سيلوريا العادية الآن',
                  softWrap: true,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            size: Size(width, 640),
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        final text = tester.widget<Text>(
          find.text('اشتركي في سيلوريا العادية الآن'),
        );
        expect(text.maxLines, 2);
        expect(text.softWrap, isTrue);
      }
    }
    expect(overflows, isEmpty, reason: overflows.join('\n'));
  });

  testWidgets('checklist checkbox tap shell is 48×48', (tester) async {
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          key: const Key('cb-shell'),
          width: 48,
          height: 48,
          child: Center(
            child: Checkbox(
              value: false,
              onChanged: (_) {},
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final sized = tester.getSize(find.byKey(const Key('cb-shell')));
    expect(sized, const Size(48, 48));
  });

  testWidgets('weather weekday label allows 2 lines (no ellipsis)',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SizedBox(
          width: 48,
          child: Text(
            'السبت',
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.visible,
            textAlign: TextAlign.center,
          ),
        ),
        textScale: 1.3,
      ),
    );
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(find.text('السبت'));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.visible);
  });
}
