// PROMPT 41A — tip belongs to local calendar date; midnight refresh; outdated offline.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/routine_storage.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/daily_tip_card.dart';
import 'package:nadara_mobile/utils/local_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalCalendar.debugNow = null;
  });

  tearDown(() {
    LocalCalendar.debugNow = null;
  });

  test('localDateKey uses device-local calendar, not UTC', () {
    // 2026-11-10 21:30 UTC == 2026-11-10 23:30 in UTC+2, 2026-11-11 00:30 in UTC+3
    final utc = DateTime.utc(2026, 11, 10, 21, 30);
    expect(
      LocalCalendar.dateKeyFor(
        utc,
        offsetMinutes: 120,
      ),
      '2026-11-10',
    );
    expect(
      LocalCalendar.dateKeyFor(
        utc,
        offsetMinutes: 180,
      ),
      '2026-11-11',
    );
  });

  test('tip reused all day; changes after local midnight', () async {
    LocalCalendar.debugNow = DateTime(2026, 11, 10, 10, 0);
    await RoutineStorage.saveDailyTip('u1', 'morning tip', languageCode: 'en');
    expect(
      await RoutineStorage.readDailyTipForToday('u1', languageCode: 'en'),
      'morning tip',
    );

    LocalCalendar.debugNow = DateTime(2026, 11, 10, 23, 59);
    expect(
      await RoutineStorage.readDailyTipForToday('u1', languageCode: 'en'),
      'morning tip',
    );

    LocalCalendar.debugNow = DateTime(2026, 11, 11, 0, 0);
    expect(
      await RoutineStorage.readDailyTipForToday('u1', languageCode: 'en'),
      isNull,
    );
    final stale = await RoutineStorage.readStaleDailyTip('u1', languageCode: 'en');
    expect(stale?.tip, 'morning tip');
    expect(stale?.isOutdated, isTrue);
  });

  test('DST spring-forward day still keys by local calendar date', () {
    // 2026-03-08 US spring forward; local calendar date is still 2026-03-08.
    final before = DateTime(2026, 3, 8, 1, 30);
    final after = DateTime(2026, 3, 8, 3, 30);
    expect(LocalCalendar.dateKey(before), '2026-03-08');
    expect(LocalCalendar.dateKey(after), '2026-03-08');
  });

  test('minutesUntilNextLocalMidnight covers staying open across midnight', () {
    LocalCalendar.debugNow = DateTime(2026, 11, 10, 23, 50, 0);
    final wait = LocalCalendar.durationUntilNextLocalMidnight();
    expect(wait.inMinutes, 10);
    expect(wait.inSeconds, greaterThan(0));
  });

  testWidgets('DailyTipCard shows midnight refresh line and outdated hint',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.dailyTipUpdatesAfterMidnight, contains('midnight'));
    expect(ar.dailyTipUpdatesAfterMidnight, isNotEmpty);
    expect(en.dailyTipMayBeOutdated, contains('outdated'));
    expect(ar.dailyTipMayBeOutdated, isNotEmpty);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: const Scaffold(
          body: DailyTipCard(
            tip: 'Drink water and wear SPF.',
            isOutdated: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text(en.dailyTipUpdatesAfterMidnight), findsOneWidget);
    expect(find.text(en.dailyTipMayBeOutdated), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
  });
}
