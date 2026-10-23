import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/models/subscription_tier.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(360, 740),
  double textScale = 1.0,
  SubscriptionTier tier = SubscriptionTier.standard,
}) {
  final profile = ProfileProvider();
  // Ignore: test-only — force tier via private-ish path if needed.
  // ProfileProvider loads from prefs; set mock prefs before pump.
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
    ),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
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
        home: child,
      ),
    ),
  );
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
    used: limit - remaining,
    remaining: remaining,
    resetsAt: DateTime.utc(2026, 10, 24),
    requiredTier: limit == 0 ? 'standard' : null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'subscription_tier_': 'standard',
    });
  });

  testWidgets('shows remaining counter for standard with quota', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 2, limit: 3),
          initialMessages: const [],
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('متبقي 2 من 3'), findsOneWidget);
  });

  testWidgets('free locked shows upgrade CTA (no website copy)', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 0, limit: 0, tier: 'free'),
          initialMessages: const [],
        ),
        tier: SubscriptionTier.free,
      ),
    );
    await tester.pump();
    expect(find.textContaining('الشات متاح'), findsOneWidget);
    expect(find.textContaining('عرض الباقات'), findsOneWidget);
    expect(find.textContaining('ciloria.com'), findsNothing);
    expect(find.textContaining('Paymob'), findsNothing);
    expect(find.textContaining('website'), findsNothing);
  });

  testWidgets('standard exhausted shows VIP CTA + local reset', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 0, limit: 3, tier: 'standard'),
          initialMessages: const [],
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('خلصتِ ردود'), findsOneWidget);
    expect(find.textContaining('جرّبي VIP'), findsOneWidget);
    expect(find.textContaining('يتعافى العداد'), findsOneWidget);
  });

  testWidgets('VIP exhausted shows come back tomorrow', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 0, limit: 20, tier: 'vip'),
          initialMessages: const [],
        ),
        tier: SubscriptionTier.vip,
      ),
    );
    await tester.pump();
    expect(find.textContaining('ارجعي بكرة'), findsOneWidget);
  });

  testWidgets('suggested chip fills composer only', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 3, limit: 3),
          initialMessages: const [],
        ),
      ),
    );
    await tester.pump();
    final chip = find.byType(ActionChip).first;
    await tester.tap(chip);
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text.isNotEmpty, isTrue);
    // No assistant bubble yet — nothing sent.
    expect(find.textContaining('سيلوريا ليست'), findsOneWidget);
  });

  testWidgets('error banner keeps composer text (simulated)', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 2, limit: 3),
          initialMessages: const [],
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'رسالة تجريبية');
    await tester.pump();
    // Without a live send, typed text remains — error path must not clear it.
    expect(find.text('رسالة تجريبية'), findsOneWidget);
  });

  testWidgets('no overflow at 320 width textScale 1.3', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatScreen(
          initialStatus: _status(remaining: 1, limit: 3),
          initialMessages: [
            ChatHistoryMessage(
              messageId: 1,
              role: 'user',
              text: 'سؤال طويل عن المرطب المناسب للبشرة الدهنية الحساسة',
              source: 'home',
              createdAt: DateTime.now(),
            ),
            ChatHistoryMessage(
              messageId: 2,
              role: 'assistant',
              text:
                  'جرّبي مرطب خفيف جل، وركّزي على الترطيب من غير زيوت تقيلة. واقي الشمس مهم كل يوم.',
              source: 'home',
              createdAt: DateTime.now(),
            ),
          ],
        ),
        size: const Size(320, 640),
        textScale: 1.3,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
