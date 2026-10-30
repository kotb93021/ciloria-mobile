import 'dart:io';

/// Unit-testable capture session for live face scan / visual skin-type check.
///
/// Owns the idle → capturing → preview|error state machine so UI widgets
/// cannot double-fire [takePicture] or upload before the user confirms.
enum LiveFaceCapturePhase { idle, capturing, preview, error }

class LiveFaceCaptureSession {
  LiveFaceCapturePhase phase = LiveFaceCapturePhase.idle;
  File? previewFile;
  Object? lastError;

  bool get isCapturing => phase == LiveFaceCapturePhase.capturing;
  bool get hasPreview =>
      phase == LiveFaceCapturePhase.preview && previewFile != null;
  bool get hasError => phase == LiveFaceCapturePhase.error;

  /// Begin a capture. Returns `false` if a capture is already in flight or a
  /// preview is waiting for confirm/retake.
  bool tryBeginCapture() {
    if (phase == LiveFaceCapturePhase.capturing ||
        phase == LiveFaceCapturePhase.preview) {
      return false;
    }
    phase = LiveFaceCapturePhase.capturing;
    lastError = null;
    previewFile = null;
    return true;
  }

  /// Successful shutter/gallery/phone-camera result.
  ///
  /// When [requireConfirm] is true, holds the file in [previewFile] until
  /// [confirmPreview] — nothing should be uploaded yet.
  void completeWithFile(File file, {required bool requireConfirm}) {
    if (requireConfirm) {
      previewFile = file;
      phase = LiveFaceCapturePhase.preview;
      return;
    }
    previewFile = file;
    phase = LiveFaceCapturePhase.idle;
  }

  /// User accepted the preview. Returns the file and clears preview state.
  File? confirmPreview() {
    if (phase != LiveFaceCapturePhase.preview || previewFile == null) {
      return null;
    }
    final file = previewFile!;
    previewFile = null;
    phase = LiveFaceCapturePhase.idle;
    return file;
  }

  /// Discard preview and return to idle so she can capture again.
  void retake() {
    previewFile = null;
    lastError = null;
    phase = LiveFaceCapturePhase.idle;
  }

  /// Capture failed — keep the screen usable (show error + try again).
  void fail(Object error) {
    lastError = error;
    previewFile = null;
    phase = LiveFaceCapturePhase.error;
  }

  void clearError() {
    if (phase == LiveFaceCapturePhase.error) {
      phase = LiveFaceCapturePhase.idle;
    }
    lastError = null;
  }
}
