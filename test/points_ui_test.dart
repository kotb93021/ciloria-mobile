import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:nadara_mobile/ui/screens/my_points_screen.dart';
import 'package:nadara_mobile/ui/screens/rewards_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(
  Widget home, {
  Locale locale = const Locale('ar'),
  required PointsProvider points,
}) {
  return MaterialApp(
    theme: SeraTheme.light,
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('ar'), Locale('en')],
    home: ChangeNotifierProvider<PointsProvider>.value(
      value: points,
      child: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  PointsBalance sampleBalance({int streak = 3}) {
    return PointsBalance.fromJson({
      'spendable_balance': 42,
      'lifetime_points': 200,
      'level': 1,
      'level_progress': {
        'level': 1,
        'current_threshold': 150,
        'next_threshold': 400,
        'points_into_level': 50,
        'points_to_next': 200,
        'progress_ratio': 0.2,
      },
      'streak': {
        'current': streak,
        'best': 5,
        'grace_available': true,
      },
      'today': {
        'day_key': '2026-10-25',
        'earned_today': 15,
        'daily_cap_remaining': 45,
        'missions': [
          {'event_type': 'app_open', 'done': true, 'points': 5},
          {'event_type': 'routine_morning', 'done': false, 'points': 10},
        ],
      },
      'week': {'week_key': '2026-10-24', 'routine_days': 2, 'goal': 5},
    });
  }

  testWidgets('points chip at 320px textScale 1.3 RTL', (tester) async {
    final points = PointsProvider();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: _wrap(const MyPointsScreen(), points: points),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('نقاطي shows data state (ar)', (tester) async {
    final points = _SeededPointsProvider(sampleBalance());
    await tester.pumpWidget(
      _wrap(const MyPointsScreen(), points: points),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('نقطة'), findsWidgets);
    expect(find.textContaining('مهام النهارده'), findsOneWidget);
    expect(find.textContaining('سلسلتك'), findsOneWidget);
    expect(find.textContaining('هدف الأسبوع'), findsOneWidget);
  });

  testWidgets('My points shows English with Locale(en)', (tester) async {
    final points = _SeededPointsProvider(sampleBalance());
    await tester.pumpWidget(
      _wrap(
        const MyPointsScreen(),
        locale: const Locale('en'),
        points: points,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('pts'), findsWidgets);
    expect(find.textContaining('Today'), findsWidgets);
    expect(find.textContaining('نقطة'), findsNothing);
    expect(find.textContaining('المكافآت'), findsNothing);
  });

  testWidgets('نقاطي loading state', (tester) async {
    final points = _LoadingPointsProvider();
    await tester.pumpWidget(
      _wrap(const MyPointsScreen(), points: points),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('نقاطي error state', (tester) async {
    final points = _ErrorPointsProvider();
    await tester.pumpWidget(
      _wrap(const MyPointsScreen(), points: points),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('حاولي تاني'), findsOneWidget);
  });

  testWidgets('المكافآت coming soon no cost disabled button', (tester) async {
    final points = _RewardsPointsProvider([
      RewardItem.fromJson({
        'id': 1,
        'title': 'كوبون خصم',
        'description': 'هنضيف المكافآت دي قريبًا',
        'cost_points': null,
        'type': 'coupon',
        'coming_soon': true,
        'active': true,
        'min_level': 0,
      }),
    ]);
    await tester.pumpWidget(
      _wrap(const RewardsScreen(), points: points),
    );
    await tester.pumpAndSettle();
    expect(find.text('المكافآت لسه بتتجهز'), findsOneWidget);
    expect(find.text('قريبًا'), findsWidgets);
    expect(find.textContaining('نقطة'), findsNothing);
    final btn = tester.widget<FilledButton>(find.byType(FilledButton).first);
    expect(btn.onPressed, isNull);
  });

  testWidgets('Rewards screen English has no Arabic chrome', (tester) async {
    final points = _RewardsPointsProvider([
      RewardItem.fromJson({
        'id': 1,
        'title': 'Discount coupon',
        'description': 'Coming soon',
        'cost_points': null,
        'type': 'coupon',
        'coming_soon': true,
        'active': true,
        'min_level': 0,
      }),
    ]);
    await tester.pumpWidget(
      _wrap(
        const RewardsScreen(),
        locale: const Locale('en'),
        points: points,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Rewards'), findsWidgets);
    expect(find.textContaining('المكافآت'), findsNothing);
    expect(find.textContaining('نقطة'), findsNothing);
  });
}

class _SeededPointsProvider extends PointsProvider {
  _SeededPointsProvider(this._seed);
  final PointsBalance _seed;

  @override
  PointsBalance? get balance => _seed;

  @override
  bool get isAvailable => true;

  @override
  bool get isLoading => false;

  @override
  Future<void> refresh() async {}
}

class _LoadingPointsProvider extends PointsProvider {
  @override
  bool get isLoading => true;

  @override
  PointsBalance? get balance => null;
}

class _ErrorPointsProvider extends PointsProvider {
  @override
  bool get isLoading => false;

  @override
  PointsBalance? get balance => null;

  @override
  String? get errorMessage => 'points_load_error';
}

class _RewardsPointsProvider extends PointsProvider {
  _RewardsPointsProvider(this._rewards);
  final List<RewardItem> _rewards;

  @override
  List<RewardItem> get rewards => _rewards;

  @override
  bool get isLoading => false;

  @override
  Future<void> loadRewards() async {}
}
