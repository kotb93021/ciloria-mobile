import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/utils/live_face_capture_session.dart';

void main() {
  group('LiveFaceCaptureSession', () {
    test('tryBeginCapture ignores second tap while capturing', () {
      final session = LiveFaceCaptureSession();
      expect(session.tryBeginCapture(), isTrue);
      expect(session.isCapturing, isTrue);
      expect(session.tryBeginCapture(), isFalse);
    });

    test('requireConfirm holds file until confirmPreview', () {
      final session = LiveFaceCaptureSession();
      expect(session.tryBeginCapture(), isTrue);
      final file = File('test_capture.jpg');
      session.completeWithFile(file, requireConfirm: true);
      expect(session.hasPreview, isTrue);
      expect(session.previewFile, file);
      // Still blocked from another capture while preview is up.
      expect(session.tryBeginCapture(), isFalse);

      final confirmed = session.confirmPreview();
      expect(confirmed, file);
      expect(session.hasPreview, isFalse);
      expect(session.phase, LiveFaceCapturePhase.idle);
    });

    test('without confirm, complete leaves idle for immediate handoff', () {
      final session = LiveFaceCaptureSession();
      session.tryBeginCapture();
      session.completeWithFile(File('x.jpg'), requireConfirm: false);
      expect(session.phase, LiveFaceCapturePhase.idle);
      expect(session.previewFile?.path, 'x.jpg');
    });

    test('fail keeps screen recoverable via clearError / retake', () {
      final session = LiveFaceCaptureSession();
      session.tryBeginCapture();
      session.fail('boom');
      expect(session.hasError, isTrue);
      expect(session.lastError, 'boom');
      session.clearError();
      expect(session.phase, LiveFaceCapturePhase.idle);
      expect(session.tryBeginCapture(), isTrue);
    });

    test('retake clears preview', () {
      final session = LiveFaceCaptureSession();
      session.tryBeginCapture();
      session.completeWithFile(File('p.jpg'), requireConfirm: true);
      session.retake();
      expect(session.hasPreview, isFalse);
      expect(session.tryBeginCapture(), isTrue);
    });
  });
}
