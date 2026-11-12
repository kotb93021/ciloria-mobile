import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/utils/api_error_l10n.dart';

/// PROMPT 51 — 429 copy is route-aware and never reads as a bad photo.
void main() {
  final ar = AppLocalizations(const Locale('ar'));
  final en = AppLocalizations(const Locale('en'));

  Future<void> pumpResolved(
    WidgetTester tester,
    AppLocalizations l10n,
    String code,
    String serverDetail,
  ) async {
    final text = resolveApiErrorMessage(
      l10n: l10n,
      code: code,
      detail: serverDetail,
      statusCode: 429,
      fallback: l10n.supportSendError,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Text(text, key: const Key('api_error_text')),
        ),
      ),
    );
  }

  testWidgets('rate_limited (scan/login per-minute) → wait-a-minute copy',
      (tester) async {
    await pumpResolved(tester, en, 'rate_limited', 'x');
    expect(find.text(en.scanErrorRateLimited), findsOneWidget);
    expect(find.text(en.scanErrorUnclearPhoto), findsNothing);

    await pumpResolved(tester, ar, 'rate_limited', 'x');
    expect(
      find.text('حاولتي كتير في دقيقة واحدة. استني دقيقة وجرّبي تاني.'),
      findsOneWidget,
    );
  });

  testWidgets('rate_limited_long (support 5/hour) → try-later copy',
      (tester) async {
    await pumpResolved(tester, en, 'rate_limited_long', 'x');
    expect(
      find.text('Too many tries. Please try again a bit later.'),
      findsOneWidget,
    );
    expect(find.text(en.scanErrorRateLimited), findsNothing);
    expect(find.text(en.scanErrorUnclearPhoto), findsNothing);

    await pumpResolved(tester, ar, 'rate_limited_long', 'x');
    expect(find.text('حاولتي كتير. جرّبي تاني بعد شوية.'), findsOneWidget);
    expect(find.text(ar.scanErrorRateLimited), findsNothing);
    expect(find.text(ar.scanErrorUnclearPhoto), findsNothing);
  });

  test('both rate-limit codes are in the code catalog', () {
    expect(apiErrorCodeCatalog.containsKey('rate_limited'), isTrue);
    expect(apiErrorCodeCatalog.containsKey('rate_limited_long'), isTrue);
  });
}
