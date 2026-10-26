import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/irritation_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/golden_routine_check.dart';
import 'package:nadara_mobile/ui/widgets/routine_checklist_section.dart';
import 'package:nadara_mobile/utils/routine_windows.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuth extends AuthProvider {
  @override
  String? get userId => '42';

  @override
  String? get token => null;
}

Widget _harness({
  required Widget child,
  DateTime Function()? now,
  Size size = const Size(390, 800),
  bool disableAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      locale: const Locale('ar'),
      theme: SeraTheme.light,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>(
            create: (_) => LanguageProvider(),
          ),
          ChangeNotifierProvider<AuthProvider>(create: (_) => _FakeAuth()),
          ChangeNotifierProvider(create: (_) => IrritationProvider()),
          ChangeNotifierProvider(create: (_) => PointsProvider()),
        ],
        child: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('inactive morning ignores taps and shows starts-at + snack',
      (tester) async {
    // Fixed evening window (22:00).
    DateTime clock() => DateTime(2026, 10, 26, 22, 30);

    await tester.pumpWidget(
      _harness(
        now: clock,
        child: RoutineChecklistSection(
          slot: RoutineChecklistSlot.morning,
          title: 'Morning',
          steps: const ['غسول', 'مرطب', 'واقي شمس'],
          accent: SeraColors.morningAccent,
          now: clock,
          morningStart: kDefaultMorningStart,
          eveningStart: kDefaultEveningStart,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('بيبدأ الساعة'), findsOneWidget);

    await tester.tap(find.byType(GoldenRoutineCheck).first);
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('روتين المساء'), findsWidgets);

    // Still unchecked (inactive).
    final check = tester.widget<GoldenRoutineCheck>(
      find.byType(GoldenRoutineCheck).first,
    );
    expect(check.value, isFalse);
  });

  testWidgets('crossing a boundary refreshes active section (fake timer)',
      (tester) async {
    var now = DateTime(2026, 10, 26, 20, 59, 59);

    await tester.pumpWidget(
      _harness(
        child: RoutineChecklistSection(
          slot: RoutineChecklistSlot.morning,
          title: 'Morning',
          steps: const ['غسول', 'مرطب'],
          accent: SeraColors.morningAccent,
          now: () => now,
          morningStart: kDefaultMorningStart,
          eveningStart: kDefaultEveningStart,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('بيبدأ الساعة'), findsNothing);

    now = DateTime(2026, 10, 26, 21, 0, 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.textContaining('بيبدأ الساعة'), findsOneWidget);
  });

  testWidgets('golden check renders and hit target is 48×48', (tester) async {
    var checked = false;
    await tester.pumpWidget(
      _harness(
        disableAnimations: true,
        child: StatefulBuilder(
          builder: (context, setState) {
            return GoldenRoutineCheck(
              value: checked,
              semanticLabel: 'step',
              onChanged: (v) => setState(() => checked = v),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final size = tester.getSize(find.byType(GoldenRoutineCheck));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byType(GoldenRoutineCheck));
    await tester.pumpAndSettle();
    expect(checked, isTrue);
    expect(
      tester.widget<GoldenRoutineCheck>(find.byType(GoldenRoutineCheck)).value,
      isTrue,
    );
  });
}
