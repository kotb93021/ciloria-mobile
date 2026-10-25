import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/data/points_offline_queue.dart';
import 'package:nadara_mobile/models/points_models.dart';
import 'package:nadara_mobile/providers/points_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PointsProvider day logic', () {
    test('localDayKey and idempotency format', () {
      final d = DateTime(2026, 10, 25, 15, 30);
      expect(PointsProvider.localDayKey(d), '2026-10-25');
      expect(
        PointsProvider.appOpenIdempotencyKey('2026-10-25'),
        'app_open:2026-10-25',
      );
    });

    test('once per day gate — second call same day skipped', () async {
      final p = PointsProvider(apiService: unreachableApi());
      await p.bootstrap(token: 't', userId: '1');
      p.debugResetAppOpenDayGate();
      final day = PointsProvider.localDayKey();
      await p.maybeSendAppOpen();
      expect(p.debugAppOpenSentDayKey, day);
      final before = await PointsOfflineQueue.load('1');
      await p.maybeSendAppOpen();
      final after = await PointsOfflineQueue.load('1');
      expect(after.length, before.length);
    });

    test('midnight rollover allows new send', () async {
      final p = PointsProvider(apiService: unreachableApi());
      await p.bootstrap(token: 't', userId: '2');
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await p.maybeSendAppOpen(now: yesterday);
      expect(
        p.debugAppOpenSentDayKey,
        PointsProvider.localDayKey(yesterday),
      );
      await p.maybeSendAppOpen(now: DateTime.now());
      expect(p.debugAppOpenSentDayKey, PointsProvider.localDayKey());
    });

    test('resume same day does not clear day gate', () async {
      final p = PointsProvider(apiService: unreachableApi());
      await p.bootstrap(token: 't', userId: '3');
      p.debugResetAppOpenDayGate();
      await p.maybeSendAppOpen();
      final day = p.debugAppOpenSentDayKey;
      await p.onAppResumed();
      expect(p.debugAppOpenSentDayKey, day);
    });
  });

  group('offline queue', () {
    test('dedupe by idempotency_key', () async {
      await PointsOfflineQueue.enqueue(
        userId: '9',
        dayKey: '2026-10-25',
        utcOffsetMinutes: 120,
        idempotencyKey: 'app_open:2026-10-25',
        nowLocal: DateTime(2026, 10, 25),
      );
      await PointsOfflineQueue.enqueue(
        userId: '9',
        dayKey: '2026-10-25',
        utcOffsetMinutes: 120,
        idempotencyKey: 'app_open:2026-10-25',
        nowLocal: DateTime(2026, 10, 25),
      );
      final items = await PointsOfflineQueue.load('9');
      expect(items.length, 1);
    });

    test('drop older than yesterday', () async {
      await PointsOfflineQueue.save('10', [
        {
          'event_type': 'app_open',
          'day_key': '2026-10-20',
          'utc_offset_minutes': 120,
          'idempotency_key': 'app_open:2026-10-20',
        },
        {
          'event_type': 'app_open',
          'day_key': '2026-10-25',
          'utc_offset_minutes': 120,
          'idempotency_key': 'app_open:2026-10-25',
        },
      ]);
      final kept = await PointsOfflineQueue.pruneStale(
        userId: '10',
        nowLocal: DateTime(2026, 10, 25),
      );
      expect(kept.length, 1);
      expect(kept.first['day_key'], '2026-10-25');
    });

    test('remove on definitive answer key', () async {
      await PointsOfflineQueue.enqueue(
        userId: '12',
        dayKey: '2026-10-25',
        utcOffsetMinutes: 120,
        idempotencyKey: 'app_open:2026-10-25',
        nowLocal: DateTime(2026, 10, 25),
      );
      await PointsOfflineQueue.removeByKey(
        userId: '12',
        idempotencyKey: 'app_open:2026-10-25',
      );
      expect(await PointsOfflineQueue.load('12'), isEmpty);
    });

    test('clear on logout clears queue', () async {
      await PointsOfflineQueue.enqueue(
        userId: '11',
        dayKey: PointsProvider.localDayKey(),
        utcOffsetMinutes: 120,
        idempotencyKey: 'app_open:x',
      );
      final p = PointsProvider(apiService: unreachableApi());
      await p.bootstrap(token: 't', userId: '11');
      await p.clearForLogout();
      expect(await PointsOfflineQueue.load('11'), isEmpty);
    });
  });

  group('tolerant parsing', () {
    test('missing fields do not crash', () {
      final bal = PointsBalance.fromJson({});
      expect(bal.spendableBalance, 0);
      expect(bal.today.missions, isEmpty);
    });

    test('event result definitive answers', () {
      expect(
        PointsEventResult.fromJson({
          'awarded': false,
          'points': 0,
          'reason': 'already_awarded',
        }).isDefinitiveAnswer,
        isTrue,
      );
      expect(
        PointsEventResult.fromJson({
          'awarded': false,
          'points': 0,
          'reason': 'disabled',
        }).isDefinitiveAnswer,
        isTrue,
      );
      expect(
        PointsEventResult.fromJson({
          'awarded': false,
          'points': 0,
          'reason': null,
        }).isDefinitiveAnswer,
        isFalse,
      );
    });

    test('404 older server hides feature via available flag', () async {
      final p = PointsProvider(apiService: NotFoundApi());
      await p.bootstrap(token: 't', userId: '99');
      // bootstrap refresh hits 404
      await p.refresh();
      expect(p.isAvailable, isFalse);
      expect(p.balance, isNull);
    });
  });
}

ApiService unreachableApi() {
  return ApiService(
    dio: Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:1',
        connectTimeout: const Duration(milliseconds: 50),
        receiveTimeout: const Duration(milliseconds: 50),
      ),
    ),
  );
}

class NotFoundApi extends ApiService {
  NotFoundApi()
      : super(dio: Dio(BaseOptions(baseUrl: 'http://example.invalid')));

  @override
  Future<Map<String, dynamic>> getPointsBalance({
    required String token,
    String languageCode = 'ar',
  }) async {
    throw ApiException('not found', statusCode: 404);
  }

  @override
  Future<PointsEventResult> postPointsEvent({
    required String token,
    required String eventType,
    required String dayKey,
    required int utcOffsetMinutes,
    required String idempotencyKey,
    String languageCode = 'ar',
  }) async {
    throw ApiException('not found', statusCode: 404);
  }

  @override
  Future<List<PointsLedgerEvent>> getPointsLedger({
    required String token,
    int limit = 30,
    String languageCode = 'ar',
  }) async {
    throw ApiException('not found', statusCode: 404);
  }
}
