import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/ui/widgets/ciloria_live_face_scan.dart';

import 'support/fake_camera_platform.dart';

/// Tiny valid JPEG so Image.file preview does not explode in tests.
Future<String> _tempJpegPath() async {
  final file = File(
    '${Directory.systemTemp.path}/ciloria_fake_capture_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
  // Minimal JPEG (1x1 pixel).
  await file.writeAsBytes(const <int>[
    0xFF, 0xD8, 0xFF, 0xDB, 0x00, 0x43, 0x00, 0x08, 0x06, 0x06, 0x07, 0x06,
    0x05, 0x08, 0x07, 0x07, 0x07, 0x09, 0x09, 0x08, 0x0A, 0x0C, 0x14, 0x0D,
    0x0C, 0x0B, 0x0B, 0x0C, 0x19, 0x12, 0x13, 0x0F, 0x14, 0x1D, 0x1A, 0x1F,
    0x1E, 0x1D, 0x1A, 0x1C, 0x1C, 0x20, 0x24, 0x2E, 0x27, 0x20, 0x22, 0x2C,
    0x23, 0x1C, 0x1C, 0x28, 0x37, 0x29, 0x2C, 0x30, 0x31, 0x34, 0x34, 0x34,
    0x1F, 0x27, 0x39, 0x3D, 0x38, 0x32, 0x3C, 0x2E, 0x33, 0x34, 0x32, 0xFF,
    0xC0, 0x00, 0x0B, 0x08, 0x00, 0x01, 0x00, 0x01, 0x01, 0x01, 0x11, 0x00,
    0xFF, 0xC4, 0x00, 0x14, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03, 0xFF, 0xC4,
    0x00, 0x14, 0x10, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x08,
    0x01, 0x01, 0x00, 0x00, 0x3F, 0x00, 0x7F, 0xFF, 0xD9,
  ]);
  return file.path;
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
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: child,
        ),
      ),
    ),
  );
}

Future<void> _tapShutter(WidgetTester tester) async {
  final shutter = find.byKey(CiloriaLiveFaceScan.shutterKey);
  expect(shutter, findsOneWidget);
  final button = tester.widget<FilledButton>(shutter);
  expect(button.onPressed, isNotNull);
  // VoidCallback discards the Future — drive it with pumps.
  button.onPressed!();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeCameraPlatform fakeCamera;
  final captured = <File>[];

  setUp(() async {
    captured.clear();
    final path = await _tempJpegPath();
    fakeCamera = FakeCameraPlatform(takePictureResult: XFile(path));
    CameraPlatform.instance = fakeCamera;
  });

  Future<void> pumpReady(
    WidgetTester tester, {
    bool requireConfirm = true,
    Locale locale = const Locale('ar'),
    FakeCameraPlatform? platform,
  }) async {
    if (platform != null) {
      fakeCamera = platform;
      CameraPlatform.instance = fakeCamera;
    }
    await tester.pumpWidget(
      _wrap(
        CiloriaLiveFaceScan(
          requireConfirm: requireConfirm,
          // Compact preview so shutter stays in the default 800×600 surface.
          aspectRatio: 4 / 3,
          // Skip ML Kit in tests; fake stream would never satisfy auto anyway.
          enableAutoCapture: false,
          captureNowAfter: Duration.zero,
          streamStopSettle: Duration.zero,
          onCaptured: captured.add,
        ),
        locale: locale,
      ),
    );
    // Allow camera bootstrap. Do not pumpAndSettle — scan-line animation loops.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets(
    '(a) shutter visible when auto never fires; tap takePicture once and advances',
    (tester) async {
      await pumpReady(tester, requireConfirm: true);

      await _tapShutter(tester);

      expect(fakeCamera.takePictureCalls, 1);
      // Confirm step — not uploaded yet.
      expect(captured, isEmpty);
      expect(find.byKey(CiloriaLiveFaceScan.usePhotoKey), findsOneWidget);

      final useBtn = tester.widget<FilledButton>(
        find.byKey(CiloriaLiveFaceScan.usePhotoKey),
      );
      useBtn.onPressed!();
      await tester.pump();
      expect(captured, hasLength(1));
      expect(captured.first.path, fakeCamera.takePictureResult.path);
    },
  );

  testWidgets('(b) second tap while capture in flight is ignored', (tester) async {
    fakeCamera.holdTakePicture = true;
    await pumpReady(tester, requireConfirm: true);

    await _tapShutter(tester);
    expect(fakeCamera.takePictureCalls, 1);

    // Shutter stays mounted but onPressed is null while capturing.
    final shutter = find.byKey(CiloriaLiveFaceScan.shutterKey);
    expect(shutter, findsOneWidget);
    expect(tester.widget<FilledButton>(shutter).onPressed, isNull);

    fakeCamera.completePendingTake();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(fakeCamera.takePictureCalls, 1);
  });

  testWidgets(
    '(c) takePicture error shows localized try-again + phone camera + gallery',
    (tester) async {
      await pumpReady(tester, requireConfirm: true, locale: const Locale('en'));
      fakeCamera.takePictureError =
          PlatformException(code: 'error', message: 'fail');

      await _tapShutter(tester);

      expect(fakeCamera.takePictureCalls, 1);
      expect(captured, isEmpty);
      expect(find.byKey(CiloriaLiveFaceScan.tryAgainKey), findsOneWidget);
      expect(find.byKey(CiloriaLiveFaceScan.phoneCameraKey), findsOneWidget);
      expect(find.byKey(CiloriaLiveFaceScan.galleryKey), findsOneWidget);
      expect(find.textContaining('Try again'), findsOneWidget);
    },
  );

  testWidgets(
    '(d) preview with retake / use photo; nothing handed off before confirm',
    (tester) async {
      await pumpReady(tester, requireConfirm: true);

      await _tapShutter(tester);

      expect(captured, isEmpty);
      expect(find.byKey(CiloriaLiveFaceScan.retakeKey), findsOneWidget);
      expect(find.byKey(CiloriaLiveFaceScan.usePhotoKey), findsOneWidget);

      tester.widget<OutlinedButton>(find.byKey(CiloriaLiveFaceScan.retakeKey)).onPressed!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(captured, isEmpty);
      expect(find.byKey(CiloriaLiveFaceScan.shutterKey), findsOneWidget);

      await _tapShutter(tester);
      tester.widget<FilledButton>(find.byKey(CiloriaLiveFaceScan.usePhotoKey)).onPressed!();
      await tester.pump();
      expect(captured, hasLength(1));
    },
  );
}
