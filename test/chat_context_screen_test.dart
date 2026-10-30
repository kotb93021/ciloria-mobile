import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/utils/chat_context_builders.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(360, 740),
  Locale locale = const Locale('en'),
}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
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
        home: child,
      ),
    ),
  );
}

ChatStatus _status({int remaining = 3, int limit = 3}) {
  return ChatStatus(
    allowed: remaining > 0,
    tier: 'standard',
    dailyLimit: limit,
    used: limit - remaining,
    remaining: remaining,
    resetsAt: DateTime.utc(2026, 10, 31),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'subscription_tier_': 'standard',
    });
  });

  testWidgets('context chip shown for product_scan and clear drops it',
      (tester) async {
    final ctx = buildProductScanChatContext(
      scanId: 11,
      productName: 'My Gel',
    );
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          source: ChatSource.productScan,
          chatContext: ctx,
          initialStatus: _status(),
          initialMessages: const [],
          initialGreeting: 'Hello about My Gel',
          initialSuggestions: const ['Why this score?', 'Fit my routine?'],
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Talking about:'), findsOneWidget);
    expect(find.textContaining('My Gel'), findsWidgets);
    expect(find.text('Hello about My Gel'), findsOneWidget);
    expect(find.textContaining('AI assistant'), findsOneWidget);

    // Clear context via ×
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.textContaining('Talking about:'), findsNothing);
  });

  testWidgets('chip open calls opener; false clears context', (tester) async {
    var opened = false;
    final ctx = buildProductScanChatContext(scanId: 1, productName: 'Gone');
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          chatContext: ctx,
          onOpenContextSource: () async {
            opened = true;
            return false; // source deleted
          },
          initialStatus: _status(),
          initialMessages: const [],
          initialGreeting: 'Hi',
          initialSuggestions: const ['Q1'],
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Talking about:'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.open_in_new_rounded));
    await tester.pump();
    expect(opened, isTrue);
    expect(find.textContaining('Talking about:'), findsNothing);
  });

  testWidgets('greeting does not change remaining quota', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          chatContext: buildDailyTipChatContext(tipText: 'Hydrate lightly'),
          initialStatus: _status(remaining: 2, limit: 3),
          initialMessages: const [],
          initialGreeting: 'About today’s tip',
          initialSuggestions: const ['Why this tip?'],
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Remaining 2 of 3'), findsOneWidget);
    expect(find.textContaining('About today’s tip'), findsOneWidget);
    // Still 2 after greeting shown — no send happened.
    expect(find.textContaining('Remaining 2 of 3'), findsOneWidget);
  });

  testWidgets('old backend (no greeting) uses local fallback', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          chatContext: buildProductScanChatContext(
            scanId: 5,
            productName: 'Serum X',
          ),
          initialStatus: _status(), // no greeting fields
          initialMessages: const [],
        ),
      ),
    );
    await tester.pump(); // post-frame fallback
    await tester.pump();
    expect(
      find.textContaining('I can see your scan of Serum X'),
      findsOneWidget,
    );
  });

  testWidgets('suggested chip prefills composer without sending', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          chatContext: buildFaceScanChatContext(faceScanId: 3),
          initialStatus: _status(),
          initialMessages: const [],
          initialGreeting: 'Face greeting',
          initialSuggestions: const ['What do my scores mean?'],
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('What do my scores mean?'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'What do my scores mean?');
  });

  testWidgets('ar locale greeting + chip RTL at 320px', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          chatContext: buildOwnedRoutineChatContext(
            missingKeys: const ['sunscreen'],
            eligibleNames: const ['Gel'],
          ),
          initialStatus: _status(),
          initialMessages: const [],
          initialGreeting: null,
          initialSuggestions: const [],
        ),
        size: const Size(320, 640),
        locale: const Locale('ar'),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('نتحدث عن:'), findsOneWidget);
    expect(find.textContaining('شايفة الروتين'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owned_routine request fields include client_context shape',
      (tester) async {
    final ctx = buildOwnedRoutineChatContext(
      missingKeys: const ['sunscreen', 'moisturizer'],
      eligibleNames: const ['Gel Cleanser'],
    );
    final fields = chatRequestContextFields(ctx);
    expect(fields['context']['type'], 'owned_routine');
    expect(
      fields['client_context']['routine_result']['missing'],
      ['sunscreen', 'moisturizer'],
    );
  });

  testWidgets('ChatStatus.fromJson tolerates missing greeting fields',
      (tester) async {
    final status = ChatStatus.fromJson({
      'allowed': true,
      'tier': 'standard',
      'daily_limit': 3,
      'used': 0,
      'remaining': 3,
      'resets_at': '2026-11-01T00:00:00Z',
    });
    expect(status.greeting, isNull);
    expect(status.suggestedQuestions, isEmpty);
    expect(status.remaining, 3);
  });

  testWidgets('ChatStatus.fromJson reads optional greeting', (tester) async {
    final status = ChatStatus.fromJson({
      'allowed': true,
      'tier': 'vip',
      'daily_limit': 20,
      'used': 1,
      'remaining': 19,
      'resets_at': '2026-11-01T00:00:00Z',
      'greeting': 'I can see your scan of My Gel.',
      'suggested_questions': [
        {'code': 'why_flagged', 'text': 'Why flagged?'},
      ],
      'greeting_context_type': 'product_scan',
    });
    expect(status.greeting, contains('My Gel'));
    expect(status.suggestedQuestions.first['text'], 'Why flagged?');
  });
}
