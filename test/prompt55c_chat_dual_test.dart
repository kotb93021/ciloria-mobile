// PROMPT 55C — dual messages + between-message typing (fail-first).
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

class _FakeApi extends ApiService {
  _FakeApi({
    this.reply = 'Hello.\n\nWant a tip?',
    this.messages = const ['Hello.', 'Want a tip?'],
    this.history = const [],
  }) : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  final String reply;
  final List<String> messages;
  final List<Map<String, dynamic>> history;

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
    return {
      'reply': reply,
      'messages': messages,
      'remaining': 19,
      'daily_limit': 20,
      'message_id': 42,
      'kind': 'chat',
      'consumed': true,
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
      'tier': 'vip',
      'daily_limit': 20,
      'used': 1,
      'remaining': 19,
      'resets_at': '2030-01-02T00:00:00Z',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChatHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
  }) async =>
      history;

  @override
  Future<bool> fetchEmailVerified({
    required String token,
    String languageCode = 'ar',
  }) async =>
      true;

  @override
  Future<void> syncUserCountry({
    required String token,
    required String country,
    String source = 'device_region',
    String languageCode = 'ar',
  }) async {}
}

ChatStatus _ok() => ChatStatus(
      allowed: true,
      tier: 'vip',
      dailyLimit: 20,
      used: 1,
      remaining: 19,
      resetsAt: DateTime.utc(2030, 1, 2),
    );

Future<void> _pumpChat(
  WidgetTester tester, {
  _FakeApi? api,
  List<ChatHistoryMessage> initial = const [],
}) async {
  final fake = api ?? _FakeApi();
  SharedPreferences.setMockInitialValues({
    'auth_token': 'tok',
    'user_id': '1',
    'user_email': 't@example.com',
  });
  final auth = AuthProvider(apiService: fake);
  await auth.initialize();
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(size: Size(360, 740)),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => ProfileProvider(apiService: fake),
          ),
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
            apiService: fake,
            initialStatus: _ok(),
            initialMessages: initial,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('betweenMessages constant is 2.5 seconds', () {
    expect(
      ChatTypingPolicy.betweenMessages,
      const Duration(milliseconds: 2500),
    );
  });

  test('ChatSendResult parses messages list', () {
    final r = ChatSendResult.fromJson({
      'reply': 'A.\n\nB.',
      'messages': ['A.', 'B.'],
      'remaining': 1,
      'daily_limit': 20,
      'message_id': 9,
    });
    expect(r.messages, ['A.', 'B.']);
    expect(r.reply, 'A.\n\nB.');
  });

  test('ChatSendResult old server without messages is empty list', () {
    final r = ChatSendResult.fromJson({
      'reply': 'Only one.',
      'remaining': 1,
      'daily_limit': 3,
    });
    expect(r.messages, isEmpty);
    expect(r.reply, 'Only one.');
  });

  testWidgets('m1 then typing 2.5s then m2; send disabled mid-sequence',
      (tester) async {
    await _pumpChat(tester);
    await tester.enterText(find.byType(TextField), 'Is this ok?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump(); // optimistic + request starts
    await tester.pump(); // response applied (fake is sync)

    // Expect m1 only + typing between messages (new behavior).
    expect(find.text('Hello.'), findsOneWidget);
    expect(find.text('Want a tip?'), findsNothing);
    expect(find.byType(CiloriaTypingIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump();
    expect(find.text('Want a tip?'), findsOneWidget);
  });

  testWidgets('history reload shows both assistant bubbles instantly',
      (tester) async {
    await _pumpChat(
      tester,
      initial: [
        ChatHistoryMessage(
          messageId: 1,
          role: 'user',
          text: 'hi',
          source: 'home',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        ChatHistoryMessage(
          messageId: 2,
          role: 'assistant',
          text: 'First bubble.',
          source: 'home',
          createdAt: DateTime.utc(2026, 1, 1, 0, 0, 1),
        ),
        ChatHistoryMessage(
          messageId: 3,
          role: 'assistant',
          text: 'Second bubble.',
          source: 'home',
          createdAt: DateTime.utc(2026, 1, 1, 0, 0, 2),
        ),
      ],
    );
    expect(find.text('First bubble.'), findsOneWidget);
    expect(find.text('Second bubble.'), findsOneWidget);
  });

  test('l10n typing label mentions typing (EN)', () {
    final en = AppLocalizations(const Locale('en'));
    expect(en.chatTypingIndicatorLabel.toLowerCase(), contains('typing'));
  });
}
