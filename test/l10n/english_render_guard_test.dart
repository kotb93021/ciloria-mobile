import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:nadara_mobile/ui/screens/my_points_screen.dart';
import 'package:nadara_mobile/ui/screens/rewards_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/daily_tip_card.dart';
import 'package:provider/provider.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

void _assertNoArabicText(WidgetTester tester) {
  final texts = tester.widgetList<Text>(find.byType(Text));
  for (final t in texts) {
    final data = t.data ?? t.textSpan?.toPlainText() ?? '';
    expect(
      _arabic.hasMatch(data),
      isFalse,
      reason: 'Arabic leaked in Text: $data',
    );
  }
  for (final tip in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
    final msg = tip.message ?? '';
    expect(
      _arabic.hasMatch(msg),
      isFalse,
      reason: 'Arabic leaked in Tooltip: $msg',
    );
  }
}

void main() {
  testWidgets('EN Home tip card + week strip has no Arabic', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        theme: SeraTheme.light,
        home: const Scaffold(
          body: DailyTipCard(
            tip: 'Drink water and wear sunscreen today.',
            week: [],
          ),
        ),
      ),
    );
    await tester.pump();
    _assertNoArabicText(tester);
  });

  testWidgets(
    'EN points + rewards chrome has no Arabic even when server sends Arabic',
    (tester) async {
      final points = _Seeded(
        PointsBalance.fromJson({
          'spendable_balance': 10,
          'lifetime_points': 10,
          'level': 0,
          'level_progress': {
            'level': 0,
            'current_threshold': 0,
            'next_threshold': 150,
            'points_into_level': 10,
            'points_to_next': 140,
            'progress_ratio': 0.1,
          },
          'streak': {'current': 1, 'best': 1, 'grace_available': false},
          'today': {
            'day_key': '2026-10-30',
            'earned_today': 5,
            'daily_cap_remaining': 55,
            'missions': [
              {'event_type': 'app_open', 'done': true, 'points': 5},
              {'event_type': 'scan_daily', 'done': false, 'points': 3},
            ],
          },
          'week': {'week_key': '2026-10-27', 'routine_days': 1, 'goal': 5},
        }),
        rewards: [
          RewardItem.fromJson({
            'id': 1,
            'title': 'كوبون خصم',
            'description': 'هنضيف المكافآت دي قريبًا',
            'type': 'coupon',
            'code': 'discount_coupon',
            'coming_soon': true,
            'active': true,
            'min_level': 0,
          }),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          theme: SeraTheme.light,
          home: ChangeNotifierProvider<PointsProvider>.value(
            value: points,
            child: const MyPointsScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      _assertNoArabicText(tester);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ar'), Locale('en')],
          theme: SeraTheme.light,
          home: ChangeNotifierProvider<PointsProvider>.value(
            value: points,
            child: const RewardsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Discount coupon'), findsOneWidget);
      expect(find.textContaining('كوبون'), findsNothing);
      _assertNoArabicText(tester);
    },
  );
}

class _Seeded extends PointsProvider {
  _Seeded(this._b, {List<RewardItem> rewards = const []}) : _rewards = rewards;
  final PointsBalance _b;
  final List<RewardItem> _rewards;
  @override
  PointsBalance? get balance => _b;
  @override
  List<RewardItem> get rewards => _rewards;
  @override
  bool get isLoading => false;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> loadRewards() async {}
}
