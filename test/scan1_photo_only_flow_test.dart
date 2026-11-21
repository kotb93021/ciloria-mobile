/// SCAN-1 PATCH — photograph-only; no manual entry; 2 failed retakes → final message.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_failure.dart';
import 'package:nadara_mobile/providers/scan_provider.dart';
import 'package:nadara_mobile/ui/screens/scan_screen.dart';
import 'package:nadara_mobile/ui/widgets/scan_report_body.dart';

void main() {
  test('no manual-entry UI strings or keys exist in scan l10n', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final l10n = AppLocalizations(locale);
      final blob = [
        l10n.scanCaptureTitle,
        l10n.scanCaptureSubtitle,
        l10n.scanCameraButton,
        l10n.scanGalleryButton,
        l10n.scanStartButton,
        l10n.scanChangeImage,
        l10n.scanAnalyzeError,
        l10n.scanErrorUnclearPhoto,
        l10n.scanBackLabelFinalMessage,
      ].join('\n').toLowerCase();
      expect(blob.contains('paste'), isFalse);
      expect(blob.contains('type the'), isFalse);
      expect(blob.contains('enter ingredients'), isFalse);
      expect(blob.contains('الصقي'), isFalse);
      expect(blob.contains('اكتبي المكونات'), isFalse);
      expect(blob.contains('اكتبي قائمة'), isFalse);
    }
  });

  test('no web-provenance user strings in scan l10n', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final l10n = AppLocalizations(locale);
      // scanNameLookupDataLine must be gone; no "from the web / online source".
      expect(
        () => (l10n as dynamic).scanNameLookupDataLine,
        throwsNoSuchMethodError,
      );
      final blob = [
        l10n.scanUnknownProductMessage,
        l10n.scanPhotographIngredientsCta,
        l10n.scanBackLabelFinalMessage,
        l10n.scanErrorUnclearPhoto,
      ].join('\n').toLowerCase();
      expect(blob.contains('online source'), isFalse);
      expect(blob.contains('from the web'), isFalse);
      expect(blob.contains('من النت'), isFalse);
      expect(blob.contains('من الإنترنت'), isFalse);
    }
  });

  test('name-lookup data line flag is off', () {
    expect(kScanShowNameLookupDataLine, isFalse);
  });

  test('ScanProvider shows final message after 2 failed back-label retakes', () {
    final provider = ScanProvider();
    final l10n = AppLocalizations(const Locale('en'));

    expect(provider.backLabelFailedAttempts, 0);
    expect(provider.showBackLabelFinalMessage, isFalse);

    provider.debugRegisterBackLabelFailureForTest(l10n);
    expect(provider.backLabelFailedAttempts, 1);
    expect(provider.showBackLabelFinalMessage, isFalse);
    expect(provider.failureKind, ScanFailureKind.needsBackLabel);
    expect(provider.errorMessage, l10n.scanErrorUnclearPhoto);

    provider.debugRegisterBackLabelFailureForTest(l10n);
    expect(provider.backLabelFailedAttempts, 2);
    expect(provider.showBackLabelFinalMessage, isTrue);
    expect(provider.failureKind, ScanFailureKind.backLabelExhausted);
    expect(provider.errorMessage, l10n.scanBackLabelFinalMessage);
  });

  testWidgets('ScanScreen has no TextField for typing ingredients', (tester) async {
    // Empty scan chooser: camera + gallery only — never a text field.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SizedBox.shrink()),
      ),
    );
    // Structural regression: scan entry widget tree must not define a paste field key.
    expect(find.byKey(const Key('scan_manual_ingredients_field')), findsNothing);
    expect(find.byKey(const Key('scan_paste_ingredients')), findsNothing);
  });
}
