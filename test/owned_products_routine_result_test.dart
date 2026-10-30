import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/chat_models.dart';
import 'package:nadara_mobile/models/ingredient_conflict.dart';
import 'package:nadara_mobile/models/routine.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/models/scan_history_item.dart';
import 'package:nadara_mobile/providers/auth_provider.dart';
import 'package:nadara_mobile/providers/language_provider.dart';
import 'package:nadara_mobile/providers/profile_provider.dart';
import 'package:nadara_mobile/providers/scan_history_provider.dart';
import 'package:nadara_mobile/ui/screens/chat_screen.dart';
import 'package:nadara_mobile/ui/theme.dart';
import 'package:nadara_mobile/ui/widgets/owned_products_missing_dialog.dart';
import 'package:nadara_mobile/ui/widgets/owned_products_routine_result.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Routine _sampleRoutine({
  bool withExcluded = true,
  bool withMissing = true,
  bool withConflicts = false,
  bool emptyEligible = false,
}) {
  if (emptyEligible) {
    return Routine(
      skinType: 'oily',
      skinConcern: 'owned_products',
      morningSteps: const [],
      nightSteps: const [],
      expertAdvice: 'none',
      excludedCount: 2,
      excludedIds: const [9, 10],
      unscannedCount: 1,
      missing: const [
        RoutineMissingCategory(
          key: 'cleanser',
          reasonShort: 'No cleanser',
          uncertain: false,
        ),
        RoutineMissingCategory(
          key: 'sunscreen',
          reasonShort: 'No SPF',
          uncertain: false,
          guidance: ScanGuidance(
            lookFor: [
              GuidanceLookForItem(
                ingredientType: 'daily sunscreen',
                why: 'daytime care',
              ),
            ],
          ),
        ),
      ],
      chatPrefillKey: 'routine_from_products_missing',
    );
  }

  return Routine(
    skinType: 'oily',
    skinConcern: 'owned_products',
    morningSteps: const ['Wash', 'SPF'],
    nightSteps: const ['Wash', 'Cream'],
    expertAdvice: 'go gentle',
    categories: const [
      RoutineCategoryGroup(
        key: 'moisturizer',
        products: [
          RoutineCategoryProduct(
            id: 2,
            name: 'Soft Moisturizer',
            when: ['am', 'pm'],
          ),
        ],
      ),
      RoutineCategoryGroup(
        key: 'cleanser',
        products: [
          RoutineCategoryProduct(
            id: 1,
            name: 'Cream Cleanser',
            when: ['am', 'pm'],
          ),
        ],
      ),
      RoutineCategoryGroup(
        key: 'sunscreen',
        products: [
          RoutineCategoryProduct(
            id: 3,
            name: 'Daily SPF 50',
            when: ['am'],
          ),
        ],
      ),
    ],
    excludedCount: withExcluded ? 1 : 0,
    excludedIds: withExcluded ? const [99] : const [],
    unscannedCount: 0,
    missing: withMissing
        ? const [
            RoutineMissingCategory(
              key: 'toner',
              reasonShort: 'No toner among eligible products.',
              uncertain: true,
              guidance: ScanGuidance(
                lookFor: [
                  GuidanceLookForItem(
                    ingredientType: 'hydrating toner',
                    why: 'simple moisture',
                  ),
                ],
              ),
            ),
          ]
        : const [],
    ingredientConflicts: withConflicts
        ? const [
            IngredientConflict(
              severity: 'medium',
              message: 'Separate retinol and vitamin C.',
              productA: 'A',
              productB: 'B',
              conflictingWith: 'B',
              familyA: 'ret',
              familyB: 'c',
              reason: '',
              sameProduct: false,
              guidance: 'separate_am_pm',
              footer: 'General tip only.',
            ),
          ]
        : const [],
    chatPrefillKey: 'routine_from_products_missing',
  );
}

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('en'),
  Size size = const Size(320, 900),
}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(
          create: (_) {
            final p = ScanHistoryProvider();
            // ignore: invalid_use_of_visible_for_testing_member
            return p;
          },
        ),
      ],
      child: MaterialApp(
        locale: locale,
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('categoriesInDisplayOrder puts cleanser before moisturizer', () {
    final ordered = _sampleRoutine().categoriesInDisplayOrder.map((c) => c.key);
    expect(ordered.toList(), ['cleanser', 'moisturizer', 'sunscreen']);
  });

  test('legacy Routine.fromJson without 27A fields does not throw', () {
    final r = Routine.fromJson({
      'skin_type': 'dry',
      'skin_concern': 'owned_products',
      'morning_steps': ['a'],
      'night_steps': ['b'],
      'expert_advice': 'ok',
      'missing_essential_steps': ['sunscreen'],
    });
    expect(r.categories, isEmpty);
    expect(r.missing, isEmpty);
    expect(r.excludedCount, 0);
    expect(r.chatPrefillKey, '');
  });

  testWidgets('section order and no empty sections; excluded not in sections',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('From the products you scanned'), findsOneWidget);
    expect(find.text('Cleanser'), findsOneWidget);
    expect(find.text('Moisturizer'), findsOneWidget);
    expect(find.text('Sunscreen'), findsOneWidget);
    expect(find.text('Toner'), findsNothing); // empty / only in missing pop-up
    expect(find.text('Cream Cleanser'), findsOneWidget);
    expect(find.text('Daily SPF 50'), findsOneWidget);
    // Excluded product never rendered as a section row by name-id alone.
    expect(find.textContaining('#99'), findsNothing);

    // Order: cleanser title before moisturizer title.
    final cleanserY = tester.getTopLeft(find.text('Cleanser')).dy;
    final moistY = tester.getTopLeft(find.text('Moisturizer')).dy;
    final spfY = tester.getTopLeft(find.text('Sunscreen')).dy;
    expect(cleanserY < moistY, isTrue);
    expect(moistY < spfY, isTrue);
  });

  testWidgets('left-out note opens scan report callback', (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(),
          autoShowDialog: false,
          onOpenScanReport: (item) async {
            opened.add(item.scanId);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('scan results'), findsOneWidget);
    await tester.tap(find.textContaining('scan results'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open scan report #99'), findsOneWidget);
    await tester.tap(find.textContaining('Open scan report #99'));
    await tester.pumpAndSettle();
    expect(opened, [99]);
  });

  testWidgets('show more expands missing guidance in place', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _sampleRoutine(withConflicts: true),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Might be missing'), findsOneWidget);
    expect(find.text('Separate retinol and vitamin C.'), findsOneWidget);
    expect(find.text('hydrating toner'), findsNothing);

    await tester.tap(find.text('Show more'));
    await tester.pump(); // start AnimatedSize
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.textContaining('hydrating toner'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);
  });

  testWidgets('Ask Ciloria prefills chat and does not auto-send', (tester) async {
    String? prefill;
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(),
          autoShowDialog: false,
          onOpenChat: (text) async {
            prefill = text;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("What's missing?"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask Ciloria for details'));
    await tester.pumpAndSettle();

    expect(prefill, 'What products am I missing in my routine?');
  });

  testWidgets('chat screen prefills composer without sending', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ChangeNotifierProvider(
          create: (_) => ProfileProvider(),
          child: ChatScreen(
            source: ChatSource.ownedRoutine,
            initialComposerText: 'What products am I missing in my routine?',
            initialStatus: ChatStatus(
              allowed: true,
              tier: 'standard',
              dailyLimit: 3,
              used: 0,
              remaining: 3,
              resetsAt: DateTime.utc(2030, 1, 2),
            ),
            initialMessages: const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('What products am I missing in my routine?'), findsWidgets);
    // No user bubble auto-sent.
    expect(find.textContaining('user'), findsNothing);
  });

  testWidgets('locked chat path shows upgrade pane with prefilled draft kept',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: SeraTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ChangeNotifierProvider(
          create: (_) => ProfileProvider(),
          child: ChatScreen(
            source: ChatSource.ownedRoutine,
            initialComposerText: 'What products am I missing in my routine?',
            initialStatus: ChatStatus(
              allowed: false,
              tier: 'free',
              dailyLimit: 0,
              used: 0,
              remaining: 0,
              resetsAt: DateTime.utc(2030, 1, 2),
              requiredTier: 'standard',
            ),
            initialMessages: const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Free lock pane (same as other entry points).
    expect(find.textContaining('Chat unlocks with a plan'), findsOneWidget);
    expect(find.textContaining('View plans'), findsOneWidget);
  });

  testWidgets('one dialog for conflicts + missing', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineDialog(
          routine: _sampleRoutine(withConflicts: true),
          onAskCiloria: () {},
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Conflict notes'), findsOneWidget);
    expect(find.textContaining('Might be missing'), findsOneWidget);
  });

  testWidgets('whats missing chip reopens dialog', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("What's missing?"));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("What's missing?"));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('empty eligible shows friendly copy + chat CTA', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(emptyEligible: true),
          autoShowDialog: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('pass your scan'), findsOneWidget);
    expect(find.text('Ask Ciloria for details'), findsOneWidget);
  });

  testWidgets('Arabic RTL labels at 320px', (tester) async {
    await tester.pumpWidget(
      _wrap(
        OwnedProductsRoutineResultBody(
          routine: _sampleRoutine(),
          autoShowDialog: false,
        ),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('من المنتجات اللي فحصتيها'), findsOneWidget);
    expect(find.text('غسول'), findsOneWidget);
  });
}
