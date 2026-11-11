import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/models/subscription_tier.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeChatApi extends ApiService {
  FakeChatApi() : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  ApiException? sendError;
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
    final err = sendError;
    if (err != null) {
      throw err;
    }
    return {
      'reply': 'رد تجريبي',
      'remaining': 1,
      'daily_limit': 3,
      'message_id': 99,
      'consumed': true,
    };
  }
}

ChatStatus _status({
  required int remaining,
  required int limit,
  String tier = 'standard',
}) {
  return ChatStatus(
    allowed: remaining > 0 && limit > 0,
    tier: tier,
    dailyLimit: limit,
    used: (limit - remaining).clamp(0, limit),
    remaining: remaining,
    resetsAt: DateTime.utc(2026, 10, 24, 0, 0),
    requiredTier: limit == 0 ? 'standard' : null,
  );
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required FakeChatApi api,
  required ChatStatus status,
  SubscriptionTier profileTier = SubscriptionTier.standard,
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
      data: const MediaQueryData(size: Size(360, 740)),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: profile),
        ],
        child: MaterialApp(
          theme: SeraTheme.light,
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          home: ChatScreen(
            apiService: api,
            initialStatus: status,
            initialMessages: const [],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  // Silence unused profileTier warning by touching subscription via prefs if needed.
  expect(profileTier, isNotNull);
}

Future<void> _typeAndSend(WidgetTester tester, String text) async {
  final ar = AppLocalizations(const Locale('ar'));
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip(ar.chatSendTooltip));
  // Prompt 44 made send async (optimistic bubble + typing hold); flush frames
  // so the failed delivery state is painted before assertions.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('403 FEATURE_LOCKED keeps text + counter, shows upgrade',
      (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException(
        'locked',
        statusCode: 403,
        featureCode: 'FEATURE_LOCKED_UPGRADE_REQUIRED',
      );
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 2, limit: 3),
      profileTier: SubscriptionTier.free,
    );
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
    await _typeAndSend(tester, 'سؤال مقفول');
    expect(api.sendCount, 1);
    expect(find.text('سؤال مقفول'), findsOneWidget);
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
    expect(find.textContaining('عرض الباقات'), findsOneWidget);
  });

  testWidgets(
      '403 FEATURE_LIMIT Standard keeps counter + VIP CTA', (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException(
        'limit',
        statusCode: 403,
        featureCode: 'FEATURE_LIMIT_REACHED',
      );
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 2, limit: 3, tier: 'standard'),
    );
    await _typeAndSend(tester, 'سؤال حد');
    expect(find.text('سؤال حد'), findsOneWidget);
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
    expect(find.textContaining('جرّبي VIP'), findsOneWidget);
    expect(find.textContaining('يتعافى العداد'), findsOneWidget);
  });

  testWidgets(
      '403 FEATURE_LIMIT VIP keeps counter + come back tomorrow', (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException(
        'limit',
        statusCode: 403,
        featureCode: 'FEATURE_LIMIT_REACHED',
      );
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 1, limit: 20, tier: 'vip'),
      profileTier: SubscriptionTier.vip,
    );
    await _typeAndSend(tester, 'سؤال VIP');
    expect(find.text('سؤال VIP'), findsOneWidget);
    expect(find.textContaining('متبقي 1 من 20'), findsOneWidget);
    expect(find.textContaining('ارجعي بكرة'), findsOneWidget);
    expect(find.textContaining('يتعافى العداد'), findsOneWidget);
  });

  testWidgets('429 keeps text + counter and shows wait message', (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException('slow', statusCode: 429);
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 2, limit: 3),
    );
    await _typeAndSend(tester, 'سريع');
    expect(find.text('سريع'), findsOneWidget);
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
    expect(find.textContaining('استني لحظة'), findsOneWidget);
  });

  testWidgets('5xx keeps text + counter', (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException('boom', statusCode: 502);
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 2, limit: 3),
    );
    await _typeAndSend(tester, 'خادم');
    expect(find.text('خادم'), findsOneWidget);
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
  });

  testWidgets('network error keeps text + counter', (tester) async {
    final api = FakeChatApi()
      ..sendError = ApiException('offline');
    await _pumpChat(
      tester,
      api: api,
      status: _status(remaining: 3, limit: 3),
    );
    await _typeAndSend(tester, 'شبكة');
    expect(find.text('شبكة'), findsOneWidget);
    expect(find.textContaining('متبقي 3 من 3'), findsOneWidget);
  });
}
