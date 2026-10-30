import 'dart:async';
import 'dart:math';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Minimal [CameraPlatform] for widget tests (no mockito).
class FakeCameraPlatform extends CameraPlatform
    with MockPlatformInterfaceMixin {
  FakeCameraPlatform({
    XFile? takePictureResult,
    this.takePictureError,
    this.cameras = const [
      CameraDescription(
        name: 'camFront',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 90,
      ),
    ],
  }) : takePictureResult = takePictureResult ?? XFile('fake_capture.jpg');

  final XFile takePictureResult;
  PlatformException? takePictureError;
  final List<CameraDescription> cameras;

  int takePictureCalls = 0;
  final List<Completer<XFile>> _pendingTakes = <Completer<XFile>>[];

  /// When true, [takePicture] waits until [completePendingTake] is called.
  bool holdTakePicture = false;

  static const int cameraId = 1;

  @override
  bool supportsImageStreaming() => true;

  @override
  Future<List<CameraDescription>> availableCameras() async => cameras;

  @override
  Future<int> createCamera(
    CameraDescription description,
    ResolutionPreset? resolutionPreset, {
    bool enableAudio = false,
  }) async =>
      cameraId;

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async =>
      cameraId;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Future<void> dispose(int cameraId) async {}

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) {
    return Stream<CameraInitializedEvent>.value(
      CameraInitializedEvent(
        cameraId,
        480,
        640,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Stream<CameraResolutionChangedEvent> onCameraResolutionChanged(
    int cameraId,
  ) =>
      const Stream.empty();

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) {
    // Keep open — CameraController listens with `.first`; Stream.empty() throws.
    return StreamController<CameraClosingEvent>.broadcast().stream;
  }

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) {
    return StreamController<CameraErrorEvent>.broadcast().stream;
  }

  @override
  Stream<VideoRecordedEvent> onVideoRecordedEvent(int cameraId) {
    return StreamController<VideoRecordedEvent>.broadcast().stream;
  }

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() {
    return Stream<DeviceOrientationChangedEvent>.value(
      const DeviceOrientationChangedEvent(DeviceOrientation.portraitUp),
    );
  }

  @override
  Future<XFile> takePicture(int cameraId) async {
    takePictureCalls += 1;
    if (takePictureError != null) {
      throw takePictureError!;
    }
    if (holdTakePicture) {
      final completer = Completer<XFile>();
      _pendingTakes.add(completer);
      return completer.future;
    }
    return takePictureResult;
  }

  void completePendingTake([XFile? file]) {
    if (_pendingTakes.isEmpty) {
      return;
    }
    _pendingTakes.removeAt(0).complete(file ?? takePictureResult);
  }

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(
    int cameraId, {
    CameraImageStreamOptions? options,
  }) {
    // Never emit frames → auto-capture gate never opens (manual shutter only).
    return const Stream.empty();
  }

  @override
  Future<void> lockCaptureOrientation(
    int cameraId,
    DeviceOrientation orientation,
  ) async {}

  @override
  Future<void> unlockCaptureOrientation(int cameraId) async {}

  @override
  Future<void> pausePreview(int cameraId) async {}

  @override
  Future<void> resumePreview(int cameraId) async {}

  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 1;

  @override
  Future<double> getMinZoomLevel(int cameraId) async => 1;

  @override
  Future<void> setZoomLevel(int cameraId, double zoom) async {}

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}

  @override
  Future<void> setExposureMode(int cameraId, ExposureMode mode) async {}

  @override
  Future<void> setExposurePoint(int cameraId, Point<double>? point) async {}

  @override
  Future<double> getMinExposureOffset(int cameraId) async => 0;

  @override
  Future<double> getMaxExposureOffset(int cameraId) async => 1;

  @override
  Future<double> getExposureOffsetStepSize(int cameraId) async => 1;

  @override
  Future<double> setExposureOffset(int cameraId, double offset) async => offset;

  @override
  Future<void> setFocusMode(int cameraId, FocusMode mode) async {}

  @override
  Future<void> setFocusPoint(int cameraId, Point<double>? point) async {}

  @override
  Widget buildPreview(int cameraId) => const SizedBox.expand(
        child: ColoredBox(color: Color(0xFF333333)),
      );

  @override
  Future<void> startVideoRecording(
    int cameraId, {
    Duration? maxVideoDuration,
  }) async {}

  @override
  Future<void> startVideoCapturing(VideoCaptureOptions options) async {}

  @override
  Future<XFile> stopVideoRecording(int cameraId) async => XFile('video.mp4');

  @override
  Future<void> pauseVideoRecording(int cameraId) async {}

  @override
  Future<void> resumeVideoRecording(int cameraId) async {}

  @override
  Future<void> setDescriptionWhileRecording(
    CameraDescription description,
  ) async {}

  @override
  Future<void> prepareForVideoRecording() async {}
}
