import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/api_service.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/ingredient_conflict.dart';
import 'package:nadara_mobile/models/irritation_models.dart';
import 'package:nadara_mobile/providers/routine_safety_provider.dart';
import 'package:nadara_mobile/ui/widgets/routine_safety_status_chip.dart';
import 'package:nadara_mobile/utils/routine_safety_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeConflictsApi extends ApiService {
  _FakeConflictsApi(this.result) : super(dio: Dio());

  final ConflictCheckResult result;
  int calls = 0;

  @override
  Future<ConflictCheckResult> checkIngredientConflicts({
    required String token,
    required List<Map<String, String>> products,
    bool includeScanHistory = false,
    String languageCode = 'ar',
  }) async {
    calls += 1;
    return result;
  }
}

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('ar'), Locale('en')],
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('status chip touch target ≥ 48', (tester) async {
    await tester.pumpWidget(
      _wrap(
        RoutineSafetyStatusChip(
          state: RoutineSafetyChipState.calm,
          tipCount: 0,
          onTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final size = tester.getSize(find.byType(InkWell));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('basic tier shows basic_message + VIP unlock chip', (tester) async {
    final safety = RoutineSafetyProvider(
      api: _FakeConflictsApi(const ConflictCheckResult()),
    );
    safety.setResultForTest(
      const ConflictCheckResult(
        isVip: false,
        conflictsBasic: [
          IngredientConflictBasic(
            ruleId: 'retinoids__vitamin_c_direct',
            severity: 'medium',
            productA: 'VitC',
            productB: 'Ret',
            slotA: 'am',
            slotB: 'pm',
            basicMessage: 'ممكن يحصل تعارض بين VitC وRet',
            footer: 'footer',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) {
            final tip = safety.result.conflictsBasic.first;
            return ListView(
              children: [
                Text(tip.basicMessage),
                Text(context.l10n.routineSafetyVipUnlockDetail),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ممكن يحصل تعارض بين VitC وRet'), findsOneWidget);
    expect(find.textContaining('اعرفي الحل بالتفصيل'), findsOneWidget);
    expect(find.textContaining('نصيحة استخدام:'), findsNothing);
  });

  testWidgets('VIP tier shows full guidance message', (tester) async {
    final safety = RoutineSafetyProvider(
      api: _FakeConflictsApi(const ConflictCheckResult()),
    );
    safety.setResultForTest(
      const ConflictCheckResult(
        isVip: true,
        conflicts: [
          IngredientConflict(
            severity: 'medium',
            message:
                'نصيحة استخدام: VitC وRet ممكن يتستخدموا في نفس الروتين، والأحسن في أوقات مختلفة — VitC الصبح وRet بالليل.',
            productA: 'VitC',
            productB: 'Ret',
            conflictingWith: 'Ret',
            familyA: 'Vit C',
            familyB: 'Ret',
            reason: '',
            sameProduct: false,
            guidance: 'separate_am_pm',
            amItem: 'VitC',
            pmItem: 'Ret',
            footer: 'footer',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      _wrap(
        ListView(
          children: [
            Text(safety.result.conflicts.first.message),
            Text(
              '${safety.result.conflicts.first.amItem} → ${safety.result.conflicts.first.pmItem}',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('نصيحة استخدام'), findsOneWidget);
    expect(find.text('VitC → Ret'), findsOneWidget);
  });

  test('provider uses mocked API for sync', () async {
    final api = _FakeConflictsApi(
      const ConflictCheckResult(
        isVip: true,
        conflicts: [
          IngredientConflict(
            severity: 'medium',
            message: 'نصيحة استخدام: test',
            productA: 'A',
            productB: 'B',
            conflictingWith: 'B',
            familyA: 'a',
            familyB: 'b',
            reason: '',
            sameProduct: false,
          ),
        ],
      ),
    );
    final safety = RoutineSafetyProvider(api: api);
    await safety.bindUser('u-api');
    // Empty maps → early return without network.
    await safety.syncMapsAndTips(
      token: 't',
      morningSteps: const [],
      eveningSteps: const [],
      shelfProducts: const ['OnlyOne'],
      scanHistory: const [],
      languageCode: 'ar',
    );
    expect(api.calls, 0);
    expect(safety.result.conflicts, isEmpty);
  });

  test('chip states from API coverage fixtures', () {
    final grey = RoutineSafetyProvider(
      api: _FakeConflictsApi(const ConflictCheckResult()),
    );
    grey.setResultForTest(
      const ConflictCheckResult(
        checkedCount: 1,
        skippedCount: 2,
        skippedNames: ['A', 'B'],
      ),
    );
    expect(
      grey.chipState(hasIrritationFinding: false),
      RoutineSafetyChipState.grey,
    );
    expect(grey.checkedCount, 1);

    final calm = RoutineSafetyProvider(
      api: _FakeConflictsApi(const ConflictCheckResult()),
    );
    calm.setResultForTest(
      const ConflictCheckResult(checkedCount: 2, skippedCount: 0),
    );
    expect(
      calm.chipState(hasIrritationFinding: false),
      RoutineSafetyChipState.calm,
    );

    final amber = RoutineSafetyProvider(
      api: _FakeConflictsApi(const ConflictCheckResult()),
    );
    amber.setResultForTest(
      const ConflictCheckResult(
        checkedCount: 2,
        conflictsBasic: [
          IngredientConflictBasic(
            ruleId: 'retinoids__aha',
            severity: 'medium',
            productA: 'A',
            productB: 'B',
            basicMessage: 'tip',
          ),
        ],
      ),
    );
    expect(
      amber.chipState(hasIrritationFinding: false),
      RoutineSafetyChipState.amber,
    );
  });

  testWidgets('hub coverage line + skipped hint copy', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) {
            final l10n = context.l10n;
            return Column(
              children: [
                Text(l10n.routineSafetyCoverageLine(1, 3)),
                Text(l10n.routineSafetySkippedScanHint),
                Text(l10n.routineSafetyChipGrey),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('فحصنا 1 من 3 منتج.'), findsOneWidget);
    expect(
      find.text('فحصي المنتج بالكاميرا عشان يدخل في الفحص'),
      findsOneWidget,
    );
    expect(
      find.text('فحصي منتجاتك بالكاميرا عشان نفحص روتينك'),
      findsOneWidget,
    );
  });

  test('manual signal kind round-trips', () {
    final json = IrritationSignal(
      id: '1',
      at: DateTime(2026, 10, 27),
      kind: IrritationSignalKind.manual,
      weight: 1,
    ).toJson();
    final parsed = IrritationSignal.fromJson(json);
    expect(parsed.kind, IrritationSignalKind.manual);
    expect(parsed.weight, 1);
  });
}
