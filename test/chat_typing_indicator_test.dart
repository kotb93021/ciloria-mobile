import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/ciloria_typing_indicator.dart';
import 'package:nadara_mobile/utils/chat_typing_policy.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DelayedFakeChatApi extends ApiService {
  DelayedFakeChatApi({
    this.delay = Duration.zero,
    this.kind = 'chat',
    this.reply = 'Hello from Ciloria',
    this.error,
  }) : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  Duration delay;
  String kind;
  String reply;
  ApiException? error;
  int sendCount = 0;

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
    sendCount++;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final err = error;
    if (err != null) {
      throw err;
    }
    return {
      'reply': reply,
      'remaining': 2,
      'daily_limit': 3,
      'message_id': 42,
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

ChatStatus _okStatus() => ChatStatus(
      allowed: true,
      tier: 'standard',
      dailyLimit: 3,
      used: 1,
      remaining: 2,
      resetsAt: DateTime.utc(2030, 1, 2),
    );

Future<void> _pumpChat(
  WidgetTester tester, {
  required DelayedFakeChatApi api,
  Locale locale = const Locale('en'),
  bool disableAnimations = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': 'test-token',
    'user_id': '1',
    'user_email': 't@example.com',
  });
  final auth = AuthProvider(apiService: api);
  await auth.initialize();
  final profile = ProfileProvider(apiService: api);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 740),
        disableAnimations: disableAnimations,
      ),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: profile),
        ],
        child: MaterialApp(
          theme: SeraTheme.light,
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          home: ChatScreen(
            apiService: api,
            initialStatus: _okStatus(),
            initialMessages: const [],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _send(WidgetTester tester, String text, {String tooltip = 'Send'}) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip(tooltip));
  await tester.pump(); // one frame after send
}

Future<void> _flushPending(WidgetTester tester) async {
  // Drain send delay + min-visible + slow-hint timers after leaving / finishing.
  await tester.pump(const Duration(seconds: 20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatTypingPolicy', () {
    test('instant reply holds until ~800ms, capped at 2s', () {
      final hold = ChatTypingPolicy.artificialHoldAfterReply(
        elapsedUntilReply: const Duration(milliseconds: 100),
        isCrisis: false,
      );
      expect(hold, const Duration(milliseconds: 700));
      expect(hold <= ChatTypingPolicy.maxArtificialHold, isTrue);
    });

    test('reply at 1.5s needs no artificial hold', () {
      final hold = ChatTypingPolicy.artificialHoldAfterReply(
        elapsedUntilReply: const Duration(milliseconds: 1500),
        isCrisis: false,
      );
      expect(hold, Duration.zero);
    });

    test('crisis reply has zero hold', () {
      final hold = ChatTypingPolicy.artificialHoldAfterReply(
        elapsedUntilReply: const Duration(milliseconds: 50),
        isCrisis: true,
      );
      expect(hold, Duration.zero);
      expect(ChatTypingPolicy.isCrisisKind('distress_support'), isTrue);
    });
  });

  testWidgets('typing indicator visible within one frame of send',
      (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(seconds: 3));
    await _pumpChat(tester, api: api);
    await _send(tester, 'Hi Ciloria');
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    expect(find.text('Hi Ciloria'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flushPending(tester);
  });

  testWidgets('reply at 100ms keeps indicator until ~800ms', (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(milliseconds: 100));
    await _pumpChat(tester, api: api);
    await _send(tester, 'Quick');
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    expect(find.text('Hello from Ciloria'), findsNothing);

    await tester.pump(const Duration(milliseconds: 750));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    expect(find.text('Hello from Ciloria'), findsOneWidget);
    await _flushPending(tester);
  });

  testWidgets('reply at 1.5s removes indicator as soon as it arrives',
      (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(milliseconds: 1500));
    await _pumpChat(tester, api: api);
    await _send(tester, 'Slowish');

    await tester.pump(const Duration(milliseconds: 1490));
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 30));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    expect(find.text('Hello from Ciloria'), findsOneWidget);
    await _flushPending(tester);
  });

  testWidgets('reply at 5s still shows indicator at 4s', (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(seconds: 5));
    await _pumpChat(tester, api: api);
    await _send(tester, 'Long');
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    expect(find.text('Hello from Ciloria'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flushPending(tester);
  });

  testWidgets('crisis reply shows immediately with no hold', (tester) async {
    final api = DelayedFakeChatApi(
      delay: const Duration(milliseconds: 40),
      kind: 'distress_support',
      reply: 'Please seek urgent care.',
    );
    await _pumpChat(tester, api: api);
    await _send(tester, 'crisis text');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    expect(find.text('Please seek urgent care.'), findsOneWidget);
    await _flushPending(tester);
  });

  testWidgets('error removes indicator and shows error; restores draft',
      (tester) async {
    final api = DelayedFakeChatApi(
      delay: const Duration(milliseconds: 80),
      error: ApiException('boom', statusCode: 500),
    );
    await _pumpChat(tester, api: api);
    await _send(tester, 'Will fail');
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CiloriaTypingIndicator), findsNothing);
    // 5xx maps to localized server error, draft restored.
    expect(find.textContaining('Server error'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'Will fail',
    );
    await _flushPending(tester);
  });

  testWidgets('leaving the screen cancels timers (no hang)', (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(seconds: 8));
    await _pumpChat(tester, api: api);
    await _send(tester, 'Leave soon');
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flushPending(tester);
  });

  testWidgets('reduce-motion uses static dots', (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(seconds: 2));
    await _pumpChat(tester, api: api, disableAnimations: true);
    await _send(tester, 'Motion off');
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flushPending(tester);
  });

  testWidgets('Arabic typing label', (tester) async {
    final api = DelayedFakeChatApi(delay: const Duration(seconds: 2));
    await _pumpChat(tester, api: api, locale: const Locale('ar'));
    await _send(tester, 'مرحبا', tooltip: 'إرسال');
    expect(find.bySemanticsLabel('سيلوريا بتجهّز رد…'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _flushPending(tester);
  });
}
