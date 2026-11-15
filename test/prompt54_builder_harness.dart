// PROMPT 54 — shared fakes for builder / home tests (not a test file).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/irritation_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/routine_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
import 'package:nadara_mobile/ui/screens/owned_products_routine_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> histRow({
  required int id,
  required String label,
  required String category,
  int score = 9,
  bool skinOk = true,
  bool flagged = false,
  String ingredients = 'Aqua, Glycerin',
}) {
  return {
    'scan_id': id,
    'product_label': label,
    'display_name': label,
    'product_name': label,
    'brand': 'Brand',
    'product_category': category,
    'ingredients_text': ingredients,
    'skin_type': 'oily',
    'compatibility_score': score / 10,
    'safety_score': score,
    'skin_type_compatibility': skinOk,
    'harmful_ingredients': flagged
        ? [
            {'name': 'Fragrance', 'risk_level': 'medium', 'reason': 'x'},
          ]
        : [],
    'medical_verdict': '',
    'scan_date': '2026-11-01T00:00:00Z',
  };
}

const kEightCategories = [
  'cleansers_removers',
  'toners_mists',
  'serums_treatments',
  'exfoliators',
  'moisturizers_barrier',
  'sun_care',
  'eye_care',
  'masks_extras',
];

List<Map<String, dynamic>> passedRows(int n) => [
      for (var i = 0; i < n; i++)
        histRow(
          id: 100 + i,
          label: 'Product ${i + 1}',
          category: kEightCategories[i % 8],
        ),
    ];

class BuilderFakeApi extends ApiService {
  BuilderFakeApi({
    this.history = const [],
    this.routineResponse,
  }) : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  final List<Map<String, dynamic>> history;
  final Map<String, dynamic>? routineResponse;
  final List<Map<String, dynamic>> generateCalls = [];

  @override
  Future<Map<String, dynamic>?> fetchRoutineFromProductsCandidates({
    required String token,
    String languageCode = 'ar',
  }) async =>
      null;

  @override
  Future<List<Map<String, dynamic>>> fetchFaceScanHistory({
    required String token,
    String languageCode = 'ar',
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> getScanHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
    int? days,
  }) async =>
      history;

  @override
  Future<Map<String, dynamic>> generateRoutineFromProducts({
    required String token,
    required List<String> products,
    String languageCode = 'ar',
    bool forLanguageChange = false,
    List<int> productIds = const [],
    List<String> goals = const [],
  }) async {
    generateCalls.add({
      'products': products,
      'product_ids': productIds,
      'goals': goals,
    });
    return routineResponse ??
        {
          'skin_type': 'oily',
          'skin_concern': 'owned_products',
          'morning_steps': [for (final p in products) '$p — AM'],
          'night_steps': [for (final p in products) '$p — PM'],
          'expert_advice': '',
          'missing': [
            {'key': 'sun_care', 'required': true, 'reason_code': 'none_owned'},
          ],
        };
  }
}

Future<BuilderFakeApi> pumpBuilder(
  WidgetTester tester, {
  String locale = 'en',
  List<String> prefillGoals = const [],
  List<Map<String, dynamic>> history = const [],
  Size size = const Size(360, 2400),
}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': 'tok',
    'user_id': '1',
    'user_email': 't@example.com',
    'app_language': locale,
    'subscription_tier_1': 'standard',
  });
  final fake = BuilderFakeApi(history: history);
  final auth = AuthProvider(apiService: fake);
  await auth.initialize();
  final scans = ScanHistoryProvider(apiService: fake);
  await scans.loadHistory(token: 'tok', languageCode: locale);
  final language = LanguageProvider();
  await language.setLocale(Locale(locale));

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: language),
        ChangeNotifierProvider(create: (_) => ProfileProvider(apiService: fake)),
        ChangeNotifierProvider(create: (_) => RoutineProvider(apiService: fake)),
        ChangeNotifierProvider(create: (_) => IrritationProvider()),
        ChangeNotifierProvider.value(value: scans),
        // PROMPT 55B: the no-verdict CTA opens ScanScreen.
        ChangeNotifierProvider<ScanProvider>(create: (_) => ScanProvider()),
      ],
      child: MaterialApp(
        theme: SeraTheme.light,
        locale: Locale(locale),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: OwnedProductsRoutineScreen(
          apiService: fake,
          prefillGoals: prefillGoals,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle(const Duration(seconds: 2));
  return fake;
}

int selectedGoalCount(WidgetTester tester) => tester
    .widgetList<FilterChip>(find.byType(FilterChip))
    .where((c) => c.selected)
    .length;
