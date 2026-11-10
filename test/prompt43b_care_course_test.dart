// PROMPT 43B — Face-scan care course CTAs, preview, Home card, chat context.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/models/chat_context.dart';
import 'package:nadara_mobile/models/face_scan_result.dart';
import 'package:nadara_mobile/providers/care_course_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/care_course_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/care_course_cta_row.dart';
import 'package:nadara_mobile/ui/widgets/care_course_home_card.dart';
import 'package:nadara_mobile/ui/widgets/care_course_preview_sheet.dart';
import 'package:nadara_mobile/utils/care_course_planner.dart';
import 'package:nadara_mobile/utils/chat_context_builders.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

FaceScanResult _scan({required int overall}) => FaceScanResult(
      faceScanId: 7,
      acneScore: overall,
      pigmentationScore: overall,
      radianceScore: overall,
      overallScore: overall,
      summary: 'Summary',
      advice: 'Advice',
      concerns: const ['acne', 'dullness'],
      scanDate: DateTime(2026, 11, 10),
    );

Widget _app({
  required Widget home,
  CareCourseProvider? care,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CareCourseProvider>.value(
        value: care ?? CareCourseProvider(reminderScheduler: _FakeReminders()),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => ProfileProvider(),
      ),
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
      home: MediaQuery(
        data: const MediaQueryData(size: Size(320, 640)),
        child: home,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('CTA kind by score: under 9 care; 9+ improvement/maintenance choice', () {
    expect(CareCoursePlanner.ctaModeForScore(8), CareCourseCtaMode.careOnly);
    expect(CareCoursePlanner.ctaModeForScore(9), CareCourseCtaMode.chooseImproveOrMaintain);
    // 8.9 vs 9.0 → int scores use 8 vs 9.
    expect(CareCoursePlanner.ctaModeForScore(8), isNot(CareCourseCtaMode.chooseImproveOrMaintain));
  });

  test('planner preview has duration, focus areas, weekly outline, disclaimer', () {
    final plan = CareCoursePlanner.plan(
      _scan(overall: 7),
      CareCourseKind.care,
      languageCode: 'en',
    );
    expect(plan.durationWeeks, greaterThan(0));
    expect(plan.focusAreas, isNotEmpty);
    expect(plan.focusAreas.first.category, isNotEmpty);
    expect(plan.focusAreas.first.why, isNotEmpty);
    expect(plan.focusAreas.first.lookFor, isNotEmpty);
    expect(plan.weeklyOutline, isNotEmpty);
    expect(plan.disclaimer, isNotEmpty);
    expect(plan.disclaimer.toLowerCase(), isNot(contains('diagnos')));
    expect(plan.disclaimer.toLowerCase(), isNot(contains('medical')));
    expect(plan.disclaimer.toLowerCase(), isNot(contains('treatment')));
  });

  test('ar/en planner strings differ', () {
    final en = CareCoursePlanner.plan(_scan(overall: 6), CareCourseKind.care, languageCode: 'en');
    final ar = CareCoursePlanner.plan(_scan(overall: 6), CareCourseKind.care, languageCode: 'ar');
    expect(en.title, isNot(ar.title));
    expect(en.disclaimer, isNot(ar.disclaimer));
  });

  testWidgets('score 8 shows care CTA; score 9 shows two choices', (tester) async {
    final en = AppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: CareCourseCtaRow(
            score: 8,
            active: false,
            onStartCare: () {},
            onStartImprovement: () {},
            onStartMaintenance: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(en.careCourseStartCareCta), findsOneWidget);
    expect(find.text(en.careCourseStartImprovementCta), findsNothing);

    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: CareCourseCtaRow(
            score: 9,
            active: false,
            onStartCare: () {},
            onStartImprovement: () {},
            onStartMaintenance: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(en.careCourseStartCareCta), findsNothing);
    expect(find.text(en.careCourseStartImprovementCta), findsOneWidget);
    expect(find.text(en.careCourseStartMaintenanceCta), findsOneWidget);
  });

  testWidgets('preview sheet shows outline and Start course', (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final plan = CareCoursePlanner.plan(
      _scan(overall: 7),
      CareCourseKind.care,
      languageCode: 'en',
    );
    var started = false;
    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 2000,
            child: CareCoursePreviewSheet(
              plan: plan,
              onStart: () => started = true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(en.careCoursePreviewDuration(plan.durationWeeks)), findsOneWidget);
    expect(find.text(en.careCourseFocusAreasTitle), findsOneWidget);
    expect(find.text(en.careCourseWeeklyOutlineTitle), findsOneWidget);
    expect(find.textContaining(plan.focusAreas.first.why), findsWidgets);
    expect(find.text(en.careCourseStartConfirm), findsOneWidget);
    await tester.ensureVisible(find.text(en.careCourseStartConfirm));
    await tester.pump();
    await tester.tap(find.text(en.careCourseStartConfirm));
    await tester.pump();
    expect(started, isTrue);
  });

  testWidgets('Home card only while course active', (tester) async {
    final care = CareCourseProvider(reminderScheduler: _FakeReminders());
    await tester.pumpWidget(
      _app(
        care: care,
        home: const Scaffold(body: CareCourseHomeCard()),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('care_course_home_card')), findsNothing);

    final plan = CareCoursePlanner.plan(
      _scan(overall: 6),
      CareCourseKind.care,
      languageCode: 'en',
    );
    await care.debugStartPlan(userId: 'u1', plan: plan);
    await tester.pump();
    expect(find.byKey(const Key('care_course_home_card')), findsOneWidget);

    await care.stopCourse();
    await tester.pump();
    expect(find.byKey(const Key('care_course_home_card')), findsNothing);
  });

  testWidgets('course screen has prefill shortcut and chat course context',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final plan = CareCoursePlanner.plan(
      _scan(overall: 6),
      CareCourseKind.care,
      languageCode: 'en',
    );
    final care = CareCourseProvider(reminderScheduler: _FakeReminders());
    await care.debugStartPlan(userId: 'u1', plan: plan);

    await tester.pumpWidget(
      _app(
        care: care,
        home: const CareCourseScreen(),
      ),
    );
    await tester.pump();
    expect(find.text(en.careCoursePrefillRoutineCta), findsOneWidget);
    expect(find.byKey(const Key('care_course_chat_entry')), findsOneWidget);

    final ctx = buildCareCourseChatContext(course: care.course!);
    expect(ctx.kind, ChatContextKind.course);
    expect(ctx.apiType, 'course');
  });

  test('reminder scheduling respects routine reminder setting (fake)', () async {
    final care = CareCourseProvider(
      reminderScheduler: _FakeReminders(),
    );
    final fake = care.reminderScheduler as _FakeReminders;
    fake.routineEnabled = false;
    final plan = CareCoursePlanner.plan(
      _scan(overall: 6),
      CareCourseKind.care,
      languageCode: 'en',
    );
    await care.debugStartPlan(userId: 'u1', plan: plan);
    expect(fake.scheduled, isFalse);

    fake.routineEnabled = true;
    await care.debugStartPlan(userId: 'u1', plan: plan);
    expect(fake.scheduled, isTrue);

    await care.stopCourse();
    expect(fake.cancelled, isTrue);
  });
}

class _FakeReminders implements CareCourseReminderScheduler {
  bool routineEnabled = true;
  bool scheduled = false;
  bool cancelled = false;

  @override
  Future<bool> areRoutineRemindersEnabled() async => routineEnabled;

  @override
  Future<void> scheduleRescanReminder({
    required String languageCode,
    required DateTime when,
    String? countryCode,
  }) async {
    scheduled = true;
  }

  @override
  Future<void> cancelRescanReminder() async {
    cancelled = true;
  }
}
