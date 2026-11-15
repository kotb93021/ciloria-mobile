// PROMPT 42B — owned-products routine builder v2.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/routine_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/ui/screens/owned_products_routine_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/utils/routine_builder_candidates.dart';
import 'package:nadara_mobile/utils/routine_builder_catalog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApi extends ApiService {
  _FakeApi({this.candidatesThrows404 = true})
      : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  final bool candidatesThrows404;

  @override
  Future<Map<String, dynamic>?> fetchRoutineFromProductsCandidates({
    required String token,
    String languageCode = 'ar',
  }) async {
    if (candidatesThrows404) return null;
    return {
      'categories': {
        'cleansers_removers': [
          {'scan_id': 1, 'label': 'Gel Cleanser', 'display_name': 'Gel Cleanser'},
        ],
      },
      'excluded_count': 2,
      'goals': ['hydration', 'soft_glow'],
      'goals_from_face_scan': false,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchFaceScanHistory({
    required String token,
    String languageCode = 'ar',
  }) async {
    return const [];
  }

  @override
  Future<List<Map<String, dynamic>>> getScanHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
    int? days,
  }) async {
    return [
      _hist(
        id: 10,
        label: 'Passed Cleanser',
        category: 'cleanser',
        safe: true,
      ),
      _hist(
        id: 11,
        label: 'Passed Moisturizer',
        category: 'moisturizer',
        safe: true,
      ),
      _hist(
        id: 12,
        label: 'Failed Serum',
        category: 'treatment',
        safe: false,
      ),
      _hist(
        id: 13,
        label: 'Mystery Jar',
        category: 'unknown',
        safe: true,
      ),
    ];
  }

  Map<String, dynamic> _hist({
    required int id,
    required String label,
    required String category,
    required bool safe,
  }) {
    return {
      'scan_id': id,
      'product_label': label,
      'display_name': label,
      'product_name': label,
      'brand': 'Brand',
      'product_category': category,
      'ingredients_text': 'Aqua',
      'skin_type': 'oily',
      'compatibility_score': safe ? 0.9 : 0.2,
      'safety_score': safe ? 9 : 3,
      'skin_type_compatibility': safe,
      'harmful_ingredients': safe
          ? []
          : [
              {
                'name': 'Fragrance',
                'risk_level': 'medium',
                'reason': 'may irritate',
              }
            ],
      'medical_verdict': 'ok',
      'scan_date': '2026-11-01T00:00:00Z',
    };
  }
}

Future<void> _pumpBuilder(WidgetTester tester, {_FakeApi? api}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': 'tok',
    'user_id': '1',
    'user_email': 't@example.com',
  });
  final fake = api ?? _FakeApi();
  final auth = AuthProvider(apiService: fake);
  await auth.initialize();
  final history = ScanHistoryProvider(apiService: fake);
  await history.loadHistory(token: 'tok', languageCode: 'en');

  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(size: Size(320, 720)),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(
            create: (_) => ProfileProvider(apiService: fake),
          ),
          ChangeNotifierProvider(
            create: (_) => RoutineProvider(apiService: fake),
          ),
          ChangeNotifierProvider.value(value: history),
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
          home: OwnedProductsRoutineScreen(apiService: fake),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('intro l10n has no safe/آمن', () {
    final en = AppLocalizations(const Locale('en'));
    final ar = AppLocalizations(const Locale('ar'));
    expect(en.ownedProductsIntro.toLowerCase(), isNot(contains('safe')));
    expect(ar.ownedProductsIntro, isNot(contains('آمن')));
    expect(en.ownedProductsIntro, contains('products you pick'));
  });

  test('max 3 goals constant', () {
    expect(kRoutineBuilderMaxGoals, 3);
  });

  test('old backend candidates null falls back without throw', () async {
    final api = _FakeApi(candidatesThrows404: true);
    final snap = await loadRoutineBuilderSnapshot(
      api: api,
      token: 'tok',
      history: [
        ScanHistoryItem.fromJson(
          {
            'scan_id': 1,
            'product_label': 'Gel',
            'display_name': 'Gel',
            'product_name': 'Gel',
            'brand': 'B',
            'product_category': 'cleanser',
            'ingredients_text': 'Aqua',
            'skin_type': 'oily',
            'compatibility_score': 0.9,
            'safety_score': 9,
            'skin_type_compatibility': true,
            'harmful_ingredients': [],
            'medical_verdict': 'ok',
            'scan_date': '2026-11-01T00:00:00Z',
          },
        ),
      ],
      faceConcerns: const [],
      languageCode: 'en',
    );
    expect(snap.fromServerCandidates, isFalse);
    expect(snap.byCategory['cleansers_removers'], isNotEmpty);
  });

  testWidgets('intro + general goals + category sections on 320px',
      (tester) async {
    final en = AppLocalizations(const Locale('en'));
    await _pumpBuilder(tester);
    expect(find.byKey(const Key('owned_products_intro')), findsOneWidget);
    expect(find.text(en.ownedProductsIntro), findsOneWidget);
    expect(find.byKey(const Key('owned_products_goals_source')), findsOneWidget);
    expect(find.text(en.ownedProductsGoalsGeneral), findsOneWidget);
    expect(find.byKey(const Key('owned_products_face_scan_cta')), findsOneWidget);

    // Max 3 goals
    await tester.tap(find.byKey(const Key('owned_goal_clearer_look')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('owned_goal_even_tone')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('owned_goal_soft_glow')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('owned_goal_hydration')));
    await tester.pump();
    final selected = tester
        .widgetList<FilterChip>(find.byType(FilterChip))
        .where((c) => c.selected)
        .length;
    expect(selected, lessThanOrEqualTo(3));

    expect(
      find.byKey(const Key('owned_cat_title_cleansers_removers')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('owned_cat_title_toners_mists')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('owned_product_10')), findsOneWidget);
    expect(
      find.byKey(const Key('owned_cat_lookfor_toners_mists')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('owned_cat_scan_toners_mists')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('owned_products_unknown_section')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('owned_products_not_included')), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('ar intro renders', (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'tok',
      'user_id': '1',
      'user_email': 't@example.com',
    });
    final fake = _FakeApi();
    final auth = AuthProvider(apiService: fake);
    await auth.initialize();
    final history = ScanHistoryProvider(apiService: fake);
    await history.loadHistory(token: 'tok', languageCode: 'ar');
    final ar = AppLocalizations(const Locale('ar'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 720)),
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(
              create: (_) => ProfileProvider(apiService: fake),
            ),
            ChangeNotifierProvider(
              create: (_) => RoutineProvider(apiService: fake),
            ),
            ChangeNotifierProvider.value(value: history),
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
            home: OwnedProductsRoutineScreen(apiService: fake),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text(ar.ownedProductsIntro), findsOneWidget);
  });

  test('home screen source opens the owned-products builder (PROMPT 54)', () {
    final src = File('lib/ui/screens/home_screen.dart').readAsStringSync();
    expect(src.contains('OwnedProductsRoutineScreen'), isTrue);
    expect(src.contains('homeOwnedProductsButton'), isTrue);
  });
}

