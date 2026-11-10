// PROMPT 44 — optimistic messaging feel + 3s typing hold + context table.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/care_course.dart';
import 'package:nadara_mobile/models/chat_context.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/ciloria_typing_indicator.dart';
import 'package:nadara_mobile/utils/chat_context_builders.dart';
import 'package:nadara_mobile/utils/chat_typing_policy.dart';
import 'package:nadara_mobile/utils/routine_safety_status.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApi extends ApiService {
  _FakeApi({
    this.delay = Duration.zero,
    this.kind = 'chat',
    this.reply = 'Hello from Ciloria',
    this.error,
  }) : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  Duration delay;
  String kind;
  String reply;
  ApiException? error;
  Map<String, dynamic>? lastSend;

  @override
  Future<Map<String, dynamic>> sendChatMessage({
    required String token,
    required String message,
    required String source,
    int? contextId,
    Map<String, dynamic>? context,
    Map<String, dynamic>? clientContext,
    String languageCode = 'ar',
  }) async {
    lastSend = {
      'source': source,
      'context_id': contextId,
      'context': context,
      'client_context': clientContext,
      'message': message,
    };
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (error != null) throw error!;
    return {
      'reply': reply,
      'remaining': 2,
      'daily_limit': 3,
      'message_id': 99,
      'kind': kind,
      'consumed': kind != 'distress_support',
    };
  }

  @override
  Future<Map<String, dynamic>> fetchChatStatus({
    required String token,
    String languageCode = 'ar',
    String? contextType,
    int? contextId,
  }) async {
    return {
      'allowed': true,
      'tier': 'standard',
      'daily_limit': 3,
      'used': 1,
      'remaining': 2,
      'resets_at': '2030-01-02T00:00:00Z',
    };
  }
}

ChatStatus _ok() => ChatStatus(
      allowed: true,
      tier: 'standard',
      dailyLimit: 3,
      used: 1,
      remaining: 2,
      resetsAt: DateTime.utc(2030, 1, 2),
    );

Future<void> _pump(
  WidgetTester tester, {
  required _FakeApi api,
  ChatContext chatContext = ChatContext.none,
  ChatSource source = ChatSource.home,
  bool reduceMotion = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': 'tok',
    'user_id': '1',
    'user_email': 't@example.com',
  });
  final auth = AuthProvider(apiService: api);
  await auth.initialize();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 740),
        disableAnimations: reduceMotion,
      ),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => ProfileProvider(apiService: api)),
        ],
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
          home: ChatScreen(
            apiService: api,
            source: source,
            chatContext: chatContext,
            initialStatus: _ok(),
            initialMessages: const [],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _tapSend(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip('Send'));
  await tester.pump(); // one frame — optimistic
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatTypingPolicy 3s', () {
    test('instant reply holds until 3s', () {
      expect(ChatTypingPolicy.minVisible, const Duration(seconds: 3));
      final hold = ChatTypingPolicy.artificialHoldAfterReply(
        elapsedUntilReply: const Duration(milliseconds: 200),
        isCrisis: false,
      );
      expect(hold, const Duration(milliseconds: 2800));
    });

    test('reply already past 3s needs no hold', () {
      expect(
        ChatTypingPolicy.artificialHoldAfterReply(
          elapsedUntilReply: const Duration(seconds: 4),
          isCrisis: false,
        ),
        Duration.zero,
      );
    });

    test('crisis zero hold', () {
      expect(
        ChatTypingPolicy.artificialHoldAfterReply(
          elapsedUntilReply: Duration.zero,
          isCrisis: true,
        ),
        Duration.zero,
      );
    });
  });

  testWidgets('instant optimistic bubble; composer cleared; no send spinner',
      (tester) async {
    final api = _FakeApi(delay: const Duration(seconds: 5));
    await _pump(tester, api: api);
    await _tapSend(tester, 'Hello now');

    expect(find.text('Hello now'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('holds reply until 3s when network is fast', (tester) async {
    final api = _FakeApi(delay: const Duration(milliseconds: 100));
    await _pump(tester, api: api);
    await _tapSend(tester, 'Quick');

    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    expect(find.text('Hello from Ciloria'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    expect(find.text('Hello from Ciloria'), findsOneWidget);
  });

  testWidgets('longer reply keeps typing until arrival after 3s', (tester) async {
    final api = _FakeApi(delay: const Duration(seconds: 5));
    await _pump(tester, api: api);
    await _tapSend(tester, 'Slow');

    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    expect(find.text('Hello from Ciloria'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Hello from Ciloria'), findsOneWidget);
  });

  testWidgets('failure keeps bubble as not sent with retry', (tester) async {
    final en = AppLocalizations(const Locale('en'));
    final api = _FakeApi(
      delay: const Duration(milliseconds: 50),
      error: ApiException('boom', statusCode: 500),
    );
    await _pump(tester, api: api);
    await _tapSend(tester, 'Keep me');

    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Keep me'), findsOneWidget);
    expect(find.text(en.chatNotSentLabel), findsOneWidget);
    expect(find.text(en.chatRetrySend), findsOneWidget);
    // Composer stays empty — text lives in the failed bubble.
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );

    // Retry succeeds.
    api.error = null;
    await tester.tap(find.text(en.chatRetrySend));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text(en.chatNotSentLabel), findsNothing);
    expect(find.text('Hello from Ciloria'), findsOneWidget);
  });

  testWidgets('crisis reply appears immediately', (tester) async {
    final api = _FakeApi(
      delay: const Duration(milliseconds: 40),
      kind: 'distress_support',
      reply: 'Please seek urgent care.',
    );
    await _pump(tester, api: api);
    await _tapSend(tester, 'help');
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    expect(find.text('Please seek urgent care.'), findsOneWidget);
  });

  test('entry-point context table — what each source sends', () {
    // Documents client payload. Server general snapshot (skin/cycle/routine/
    // face/product/active course) is composed in 34A/43A on the backend.
    final product = buildProductScanChatContext(scanId: 11, productName: 'Gel');
    expect(product.toApiContext(), {'type': 'product_scan', 'id': 11});
    expect(product.toClientContextPayload(), isNull);

    final face = buildFaceScanChatContext(faceScanId: 22);
    expect(face.toApiContext(), {'type': 'face_scan', 'id': 22});

    final routine = buildOwnedRoutineChatContext(
      missingKeys: ['sunscreen'],
      eligibleNames: ['Cleanser A'],
    );
    expect(routine.toApiContext(), {'type': 'owned_routine'});
    expect(routine.toClientContextPayload()?['routine_result'], isNotNull);

    final hub = buildSafetyHubChatContext(
      status: RoutineSafetyChipState.calm,
      suspectNames: const [],
    );
    expect(hub.toApiContext(), {'type': 'safety_hub'});
    expect(hub.toClientContextPayload()?['hub_status'], isNotNull);

    final tip = buildDailyTipChatContext(tipText: 'Drink water');
    expect(tip.toApiContext(), {'type': 'daily_tip'});
    expect(tip.toClientContextPayload()?['tip_text'], isNotEmpty);

    final course = CareCourse.fromServer(
      {
        'id': 1,
        'type': 'care',
        'title': 'Care course',
        'status': 'active',
        'start_at': '2026-11-10T00:00:00Z',
        'duration_weeks': 4,
        'duration_days': 28,
        'linked_face_scan_id': 7,
        'focus': [
          {
            'category': 'serums_treatments',
            'concern': 'acne',
            'reason': 'Breakout focus',
            'look_for': ['niacinamide', 'gentle actives'],
            'duration_days': 28,
          },
        ],
        'weekly_outline': [
          {'week': 1, 'title': 'Week 1', 'bullets': ['Start gentle']},
        ],
        'disclaimer': 'Educational only.',
      },
      userId: 'u1',
    );
    final courseCtx = buildCareCourseChatContext(course: course);
    expect(courseCtx.apiType, 'course');
    expect(courseCtx.toClientContextPayload()?['course_kind'], 'care');

    expect(ChatContext.none.toApiContext(), isNull);
  });
}
