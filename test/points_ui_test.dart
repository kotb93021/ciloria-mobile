import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:nadara_mobile/ui/screens/my_points_screen.dart';
import 'package:nadara_mobile/ui/screens/rewards_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // Inject via cache-like path: set available by using a custom notifier field
    // Use a wrapper that shows chip when balance set through public API after cache.
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: MaterialApp(
          theme: SeraTheme.light,
          locale: const Locale('ar'),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: ChangeNotifierProvider<PointsProvider>.value(
            value: points,
            child: const Scaffold(body: MyPointsScreen()),
          ),
        ),
      ),
    );
    await tester.pump();
    // Empty/unavailable — no crash at 320 / scale 1.3 / RTL
    expect(tester.takeException(), isNull);
  });

  testWidgets('نقاطي shows data state', (tester) async {
    final points = _SeededPointsProvider(sampleBalance());
    await tester.pumpWidget(
      MaterialApp(
        theme: SeraTheme.light,
        home: ChangeNotifierProvider<PointsProvider>.value(
          value: points,
          child: const MyPointsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('نقطة'), findsWidgets);
    expect(find.textContaining('مهام النهارده'), findsOneWidget);
    expect(find.textContaining('سلسلتك'), findsOneWidget);
    expect(find.textContaining('هدف الأسبوع'), findsOneWidget);
  });

  testWidgets('نقاطي loading state', (tester) async {
    final points = _LoadingPointsProvider();
    await tester.pumpWidget(
      MaterialApp(
        theme: SeraTheme.light,
        home: ChangeNotifierProvider<PointsProvider>.value(
          value: points,
          child: const MyPointsScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('نقاطي error state', (tester) async {
    final points = _ErrorPointsProvider();
    await tester.pumpWidget(
      MaterialApp(
        theme: SeraTheme.light,
        home: ChangeNotifierProvider<PointsProvider>.value(
          value: points,
          child: const MyPointsScreen(),
        ),
      ),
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
      MaterialApp(
        theme: SeraTheme.light,
        home: ChangeNotifierProvider<PointsProvider>.value(
          value: points,
          child: const RewardsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('المكافآت لسه بتتجهز'), findsOneWidget);
    expect(find.text('قريبًا'), findsWidgets);
    expect(find.textContaining('نقطة'), findsNothing);
    final btn = tester.widget<FilledButton>(find.byType(FilledButton).first);
    expect(btn.onPressed, isNull);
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

  @override
  Future<void> refresh() async {}
}

class _ErrorPointsProvider extends PointsProvider {
  @override
  bool get isLoading => false;

  @override
  PointsBalance? get balance => null;

  @override
  String? get errorMessage => 'خطأ تجريبي';

  @override
  Future<void> refresh() async {}
}

class _RewardsPointsProvider extends PointsProvider {
  _RewardsPointsProvider(this._items);
  final List<RewardItem> _items;

  @override
  List<RewardItem> get rewards => _items;

  @override
  Future<void> loadRewards() async {}
}
