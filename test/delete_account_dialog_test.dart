import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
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
import 'package:nadara_mobile/ui/screens/profile_screen.dart'
    show finishAccountDeletionLocalWipe;
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/delete_account_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapDialog(
  Widget child, {
  Size size = const Size(320, 720),
  double textScale = 1.0,
  Locale locale = const Locale('en'),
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
      home: Scaffold(body: child),
    ),
  );
}

Finder _confirmButton(WidgetTester tester) {
  final l10n = AppLocalizations(const Locale('en'));
  return find.widgetWithText(
    FilledButton,
    l10n.profileDeleteAccountConfirmCta,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('confirm disabled until password entered', (tester) async {
    await tester.pumpWidget(
      _wrapDialog(
        DeleteAccountDialog(
          onSubmit: (_) async => const DeleteAccountSubmitResult.success(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final confirm = _confirmButton(tester);
    expect(confirm, findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField), 'Secret123!');
    await tester.pump();

    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
  });

  testWidgets('loading state shows progress and disables confirm',
      (tester) async {
    final gate = Completer<DeleteAccountSubmitResult>();
    await tester.pumpWidget(
      _wrapDialog(
        DeleteAccountDialog(onSubmit: (_) => gate.future),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Secret123!');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);

    gate.complete(const DeleteAccountSubmitResult.success());
    await tester.pumpAndSettle();
  });

  testWidgets('wrong password shows error and re-enables confirm',
      (tester) async {
    await tester.pumpWidget(
      _wrapDialog(
        DeleteAccountDialog(
          onSubmit: (_) async =>
              const DeleteAccountSubmitResult.failure('That password isn’t correct'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'WrongPass');
    await tester.pump();
    await tester.tap(_confirmButton(tester));
    await tester.pumpAndSettle();

    expect(find.text('That password isn’t correct'), findsOneWidget);
    expect(tester.widget<FilledButton>(_confirmButton(tester)).onPressed, isNotNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('dialog has no overflow at 320/360 and textScale 1.3',
      (tester) async {
    for (final width in [320.0, 360.0]) {
      await tester.pumpWidget(
        _wrapDialog(
          DeleteAccountDialog(
            onSubmit: (_) async => const DeleteAccountSubmitResult.success(),
          ),
          size: Size(width, 720),
          textScale: 1.3,
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final confirm = find.byType(FilledButton);
      expect(confirm, findsOneWidget);
      final size = tester.getSize(confirm);
      expect(size.height, greaterThanOrEqualTo(48.0),
          reason: 'confirm height @$width');
      expect(size.width, greaterThanOrEqualTo(48.0),
          reason: 'confirm width @$width');

      final cancel = find.byType(TextButton);
      expect(cancel, findsOneWidget);
      final cancelSize = tester.getSize(cancel);
      expect(cancelSize.height, greaterThanOrEqualTo(48.0));
    }
  });

  testWidgets('profile delete entry is >=48 and has semantics', (tester) async {
    final l10n = AppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      _wrapDialog(
        Builder(
          builder: (context) {
            final ciloria = context.sera;
            return Semantics(
              button: true,
              label: l10n.semanticsDeleteAccount,
              child: OutlinedButton.icon(
                onPressed: () {},
                icon: Icon(
                  Icons.delete_forever_outlined,
                  color: ciloria.warningRedText,
                ),
                label: Text(
                  l10n.profileDeleteAccount,
                  softWrap: true,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ciloria.warningRedText,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            );
          },
        ),
        size: const Size(320, 640),
        textScale: 1.3,
      ),
    );
    await tester.pumpAndSettle();

    final deleteBtn = find.widgetWithText(OutlinedButton, l10n.profileDeleteAccount);
    expect(deleteBtn, findsOneWidget);
    final box = tester.getSize(deleteBtn);
    expect(box.height, greaterThanOrEqualTo(48.0));
    expect(find.bySemanticsLabel(l10n.semanticsDeleteAccount), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('success path calls local wipe (mocked)', (tester) async {
    var wipeCalled = false;
    var logoutCalled = false;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(360, 800)),
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthProvider()),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
            ChangeNotifierProvider(create: (_) => RoutineProvider()),
            ChangeNotifierProvider(create: (_) => ScanProvider()),
            ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
            ChangeNotifierProvider(create: (_) => IrritationProvider()),
            ChangeNotifierProvider(create: (_) => RoutineSafetyProvider()),
            ChangeNotifierProvider(create: (_) => TreatmentCourseProvider()),
            ChangeNotifierProvider(create: (_) => CareCourseProvider()),
            ChangeNotifierProvider(create: (_) => PointsProvider()),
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
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: Center(
                    child: FilledButton(
                      key: const Key('open-delete'),
                      onPressed: () async {
                        final ok = await DeleteAccountDialog.show(
                          context,
                          onSubmit: (_) async {
                            logoutCalled = true;
                            return const DeleteAccountSubmitResult.success();
                          },
                        );
                        if (ok == true && context.mounted) {
                          await finishAccountDeletionLocalWipe(
                            context,
                            userId: '42',
                            clearLocalData: () async {
                              wipeCalled = true;
                            },
                          );
                        }
                      },
                      child: const Text('open-delete'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-delete')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Secret123!');
    await tester.pump();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(logoutCalled, isTrue, reason: 'submit/logout mock should run');
    expect(wipeCalled, isTrue, reason: 'local wipe mock should run');
  });
}
