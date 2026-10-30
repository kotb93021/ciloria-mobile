import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/face_capture_gate.dart';
import '../../utils/live_face_capture_session.dart';
import '../theme.dart';

/// Reusable live face-scan capture: front camera + ML Kit face detection,
/// brand scan-line overlay, and auto-capture when the face passes
/// [evaluateFaceCaptureGate] for [requiredGoodFrames] consecutive frames
/// (and [stableDuration]).
///
/// Manual shutter is always available (auto is a bonus, never the only path).
/// Used by face skin scan and the visual skin-type check.
class CiloriaLiveFaceScan extends StatefulWidget {
  const CiloriaLiveFaceScan({
    super.key,
    required this.onCaptured,
    this.enabled = true,
    this.aspectRatio = 3 / 4,
    this.stableDuration = const Duration(milliseconds: 1500),
    this.requiredGoodFrames = 4,
    this.captureNowAfter = const Duration(seconds: 7),
    this.fillLightAfter = const Duration(seconds: 3),
    this.showDiagnostics = false,
    this.borderRadius,
    this.requireConfirm = false,
    this.streamStopSettle = const Duration(milliseconds: 80),
    this.enableAutoCapture = true,
  });

  static const shutterKey = ValueKey<String>('ciloria_face_shutter');
  static const retakeKey = ValueKey<String>('ciloria_face_retake');
  static const usePhotoKey = ValueKey<String>('ciloria_face_use_photo');
  static const tryAgainKey = ValueKey<String>('ciloria_face_try_again');
  static const phoneCameraKey = ValueKey<String>('ciloria_face_phone_camera');
  static const galleryKey = ValueKey<String>('ciloria_face_gallery');

  /// Called once with a JPEG/PNG file from the front camera or the gallery.
  /// When [requireConfirm] is true, only after she taps "use this photo".
  final ValueChanged<File> onCaptured;

  /// When false, preview may stay but detection/capture pause.
  final bool enabled;

  final double aspectRatio;
  final Duration stableDuration;

  /// Consecutive frames that must pass the gate before auto-capture.
  final int requiredGoodFrames;

  /// Kept for diagnostics timing; shutter is always visible regardless.
  final Duration captureNowAfter;

  /// Continuous "too dark" time before the white fill-light frame turns on.
  final Duration fillLightAfter;

  /// Initial state of the hidden diagnostics overlay (7 taps on the
  /// "Live scan" label toggles it at runtime).
  final bool showDiagnostics;
  final BorderRadius? borderRadius;

  /// When true (visual skin-type), show retake / use-this-photo before
  /// calling [onCaptured]. Face-scan keeps false (unchanged handoff).
  final bool requireConfirm;

  /// Pause after stopping the image stream before [takePicture] (Android).
  /// Tests may set [Duration.zero] so pumps do not race the settle delay.
  final Duration streamStopSettle;

  /// When false, skip ML Kit + image stream (manual shutter / gallery only).
  /// Used by widget tests so FaceDetector platform channels are not required.
  final bool enableAutoCapture;

  @override
  State<CiloriaLiveFaceScan> createState() => _CiloriaLiveFaceScanState();
}

class _CiloriaLiveFaceScanState extends State<CiloriaLiveFaceScan>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  FaceDetector? _detector;
  late final AnimationController _scanLine;

  bool _initializing = true;
  String? _error;
  bool _busyFrame = false;
  final LiveFaceCaptureSession _session = LiveFaceCaptureSession();
  bool _handedOff = false;

  // Gate state.
  DateTime? _goodSince;
  int _goodFrames = 0;
  bool _wasTooDark = false;
  FaceCaptureFailReason? _failReason;
  bool _hasEvaluated = false;
  InputImageRotation? _rotation;

  // Manual fallbacks (phone camera / gallery).
  Timer? _manualTimer;
  final ImagePicker _picker = ImagePicker();
  bool _pickingExternal = false;
  static const _logTag = '[CiloriaLiveFaceScan]';

  // Optional fill light (white frame) when persistently too dark.
  DateTime? _darkSince;
  bool _fillLight = false;

  // Hidden diagnostics (7 taps on the "Live scan" label).
  static const _diagnosticsTapGoal = 7;
  static const _diagnosticsTapWindow = Duration(seconds: 3);
  late bool _showDiagnostics = widget.showDiagnostics;
  int _diagTaps = 0;
  DateTime? _lastDiagTap;
  final ValueNotifier<_GateDiagnostics?> _diagnostics =
      ValueNotifier<_GateDiagnostics?>(null);

  CameraDescription? _frontCamera;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  void initState() {
    super.initState();
    _scanLine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _bootstrap();
  }

  @override
  void didUpdateWidget(covariant CiloriaLiveFaceScan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      unawaited(_stopStream());
    } else if (!oldWidget.enabled && widget.enabled && !_handedOff) {
      unawaited(_startStream());
    }
  }

  @override
  void dispose() {
    _manualTimer?.cancel();
    // Fill light is a widget-local white frame; dropping state on dispose
    // restores the normal UI (no global screen brightness is changed).
    _fillLight = false;
    _scanLine.dispose();
    _diagnostics.dispose();
    unawaited(_tearDown());
    super.dispose();
  }

  Future<void> _tearDown() async {
    await _stopStream();
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
    await _detector?.close();
    _detector = null;
  }

  Future<void> _bootstrap() async {
    setState(() {
      _initializing = true;
      _error = null;
    });

    try {
      final cameras = await availableCameras();
      CameraDescription? front;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          front = camera;
          break;
        }
      }
      front ??= cameras.isNotEmpty ? cameras.first : null;
      _frontCamera = front;
      if (_frontCamera == null) {
        throw CameraException('NoCamera', 'No camera available');
      }

      if (widget.enableAutoCapture) {
        try {
          _detector = FaceDetector(
            options: FaceDetectorOptions(
              performanceMode: FaceDetectorMode.fast,
              enableTracking: true,
              minFaceSize: 0.18,
            ),
          );
        } catch (e, st) {
          // Manual shutter still works without ML Kit (auto-capture disabled).
          debugPrint('$_logTag FaceDetector init failed: $e\n$st');
          _detector = null;
        }
      } else {
        _detector = null;
      }

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _controller = controller;
      _armManualTimer();

      setState(() => _initializing = false);
      if (widget.enabled) {
        await _startStream();
      }
    } on CameraException catch (e, st) {
      debugPrint('$_logTag camera bootstrap CameraException: $e\n$st');
      if (!mounted) {
        return;
      }
      setState(() {
        _initializing = false;
        _error = context.l10n.faceScanCameraError;
      });
    } catch (e, st) {
      debugPrint('$_logTag camera bootstrap failed: $e\n$st');
      if (!mounted) {
        return;
      }
      setState(() {
        _initializing = false;
        _error = context.l10n.faceScanCameraError;
      });
    }
  }

  Future<void> _startStream() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isStreamingImages ||
        _handedOff ||
        _session.hasPreview ||
        _detector == null ||
        !widget.enabled) {
      return;
    }
    if (!controller.supportsImageStreaming()) {
      debugPrint('$_logTag image streaming unsupported; manual shutter only');
      return;
    }
    try {
      await controller.startImageStream(_onCameraImage);
    } catch (e, st) {
      debugPrint('$_logTag startImageStream failed: $e\n$st');
    }
  }

  Future<void> _stopStream() async {
    final controller = _controller;
    if (controller == null || !controller.value.isStreamingImages) {
      return;
    }
    try {
      await controller.stopImageStream();
    } catch (e, st) {
      debugPrint('$_logTag stopImageStream failed: $e\n$st');
    }
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (!widget.enabled ||
        _busyFrame ||
        _session.isCapturing ||
        _handedOff ||
        _session.hasPreview ||
        _detector == null ||
        _controller == null) {
      return;
    }
    _busyFrame = true;
    try {
      final input = _inputImageFromCameraImage(image);
      if (input == null) {
        return;
      }
      final faces = await _detector!.processImage(input);
      if (!mounted ||
          _session.isCapturing ||
          _handedOff ||
          _session.hasPreview) {
        return;
      }
      final metrics = _buildMetrics(faces, image);
      final reason = evaluateFaceCaptureGate(
        metrics,
        wasTooDark: _wasTooDark,
      );
      final now = DateTime.now();

      // Hysteresis: latch "too dark"; release only once a face is present and
      // brightness cleared the (higher) recover threshold, i.e. the gate
      // returned something other than tooDark for a real face.
      if (reason == FaceCaptureFailReason.tooDark) {
        _wasTooDark = true;
      } else if (metrics.faceCount == 1) {
        _wasTooDark = false;
      }

      var capture = false;
      if (reason == null) {
        _goodFrames++;
        _goodSince ??= now;
        capture = _goodFrames >= widget.requiredGoodFrames &&
            now.difference(_goodSince!) >= widget.stableDuration;
      } else {
        _goodFrames = 0;
        _goodSince = null;
      }

      _updateFillLight(reason, now);
      _publishGateState(reason, metrics);

      if (capture) {
        await _capture();
      }
    } catch (e, st) {
      // Keep streaming; transient ML Kit / format glitches are expected.
      debugPrint('$_logTag frame processing glitch: $e\n$st');
    } finally {
      _busyFrame = false;
    }
  }

  /// Whether ML Kit coordinates live in a 90/270° rotated (upright) frame.
  bool get _swapsAxes =>
      _rotation == InputImageRotation.rotation90deg ||
      _rotation == InputImageRotation.rotation270deg;

  /// Builds gate metrics. ML Kit boxes are expressed in the *upright*
  /// (rotated) image, so ratios use rotated dimensions; brightness is sampled
  /// from the raw buffer inside the face box only (not the whole frame).
  FaceCaptureMetrics _buildMetrics(List<Face> faces, CameraImage image) {
    final rawW = image.width.toDouble();
    final rawH = image.height.toDouble();
    final upW = _swapsAxes ? rawH : rawW;
    final upH = _swapsAxes ? rawW : rawH;

    if (faces.isEmpty || upW <= 0 || upH <= 0) {
      return FaceCaptureMetrics(
        faceCount: 0,
        centerX: 0.5,
        centerY: 0.5,
        faceWidthRatio: 0,
        faceHeightRatio: 0,
        yawAbs: 0,
        pitchAbs: 0,
        rollAbs: 0,
        // Diagnostics only: central region luminance when no face is found.
        faceBrightness: _faceBrightness(
          image,
          Rect.fromLTWH(upW * 0.25, upH * 0.2, upW * 0.5, upH * 0.5),
        ),
      );
    }

    // Largest face drives the metrics; faceCount still reports all faces.
    var face = faces.first;
    for (final f in faces) {
      if (f.boundingBox.width * f.boundingBox.height >
          face.boundingBox.width * face.boundingBox.height) {
        face = f;
      }
    }
    final box = face.boundingBox;

    return FaceCaptureMetrics(
      faceCount: faces.length,
      centerX: box.center.dx / upW,
      centerY: box.center.dy / upH,
      faceWidthRatio: box.width / upW,
      faceHeightRatio: box.height / upH,
      yawAbs: face.headEulerAngleY?.abs() ?? 0,
      pitchAbs: face.headEulerAngleX?.abs() ?? 0,
      rollAbs: face.headEulerAngleZ?.abs() ?? 0,
      faceBrightness: _faceBrightness(image, box),
    );
  }

  /// Mean luminance (0–255) inside the central 70% of [upright] (a rect in the
  /// rotated/upright frame), sampled on a coarse grid.
  ///
  /// Android: Y plane of NV21 / YUV420. iOS: BGRA average luminance.
  double _faceBrightness(CameraImage image, Rect upright) {
    if (image.planes.isEmpty) {
      return 128;
    }
    final rawW = image.width;
    final rawH = image.height;
    final upW = _swapsAxes ? rawH : rawW;
    final upH = _swapsAxes ? rawW : rawH;

    // Shrink to the inner 70% to avoid hair/background at box edges.
    final inner = Rect.fromCenter(
      center: upright.center,
      width: upright.width * 0.7,
      height: upright.height * 0.7,
    );
    final left = inner.left.clamp(0, upW - 1).toDouble();
    final right = inner.right.clamp(0, upW - 1).toDouble();
    final top = inner.top.clamp(0, upH - 1).toDouble();
    final bottom = inner.bottom.clamp(0, upH - 1).toDouble();
    if (right <= left || bottom <= top) {
      return 128;
    }

    // Map upright coordinates back to raw buffer coordinates.
    Offset toRaw(double u, double v) {
      switch (_rotation) {
        case InputImageRotation.rotation90deg:
          return Offset(v, rawH - 1 - u);
        case InputImageRotation.rotation180deg:
          return Offset(rawW - 1 - u, rawH - 1 - v);
        case InputImageRotation.rotation270deg:
          return Offset(rawW - 1 - v, u);
        case InputImageRotation.rotation0deg:
        case null:
          return Offset(u, v);
      }
    }

    final a = toRaw(left, top);
    final b = toRaw(right, bottom);
    final x0 = math.max(0, math.min(a.dx, b.dx).floor());
    final x1 = math.min(rawW - 1, math.max(a.dx, b.dx).ceil());
    final y0 = math.max(0, math.min(a.dy, b.dy).floor());
    final y1 = math.min(rawH - 1, math.max(a.dy, b.dy).ceil());
    if (x1 <= x0 || y1 <= y0) {
      return 128;
    }

    final plane = image.planes.first;
    final bytes = plane.bytes;
    final stride = plane.bytesPerRow;
    final stepX = math.max(1, (x1 - x0) ~/ 32);
    final stepY = math.max(1, (y1 - y0) ~/ 32);
    final isBgra = image.format.group == ImageFormatGroup.bgra8888 ||
        (!Platform.isAndroid && image.planes.length == 1);

    var sum = 0.0;
    var count = 0;
    for (var y = y0; y <= y1; y += stepY) {
      for (var x = x0; x <= x1; x += stepX) {
        if (isBgra) {
          final i = y * stride + x * 4;
          if (i + 2 >= bytes.length) {
            continue;
          }
          // BGRA byte order; Rec.601 luma.
          sum += 0.114 * bytes[i] + 0.587 * bytes[i + 1] + 0.299 * bytes[i + 2];
        } else {
          final i = y * stride + x;
          if (i >= bytes.length) {
            continue;
          }
          sum += bytes[i]; // Y plane (NV21 / YUV420).
        }
        count++;
      }
    }
    return count == 0 ? 128 : sum / count;
  }

  void _updateFillLight(FaceCaptureFailReason? reason, DateTime now) {
    if (_fillLight) {
      return; // Sticky until reset/dispose to avoid flicker.
    }
    if (reason == FaceCaptureFailReason.tooDark) {
      _darkSince ??= now;
      if (now.difference(_darkSince!) >= widget.fillLightAfter) {
        _fillLight = true;
      }
    } else if (reason != FaceCaptureFailReason.noFace) {
      _darkSince = null;
    }
  }

  void _publishGateState(
    FaceCaptureFailReason? reason,
    FaceCaptureMetrics metrics,
  ) {
    _diagnostics.value = _GateDiagnostics(
      metrics: metrics,
      reason: reason,
      goodFrames: _goodFrames,
      wasTooDark: _wasTooDark,
      fillLight: _fillLight,
    );
    if (!mounted) {
      return;
    }
    final changed = !_hasEvaluated ||
        reason != _failReason ||
        _fillLight != _fillLightShown;
    if (changed) {
      _hasEvaluated = true;
      _failReason = reason;
      _fillLightShown = _fillLight;
      setState(() {});
    }
  }

  bool _fillLightShown = false;

  void _armManualTimer() {
    // Shutter is always visible; timer kept only so captureNowAfter still
    // documents the legacy "bonus auto then manual" cadence in diagnostics.
    _manualTimer?.cancel();
    _manualTimer = Timer(widget.captureNowAfter, () {
      if (!mounted || _handedOff) {
        return;
      }
      // No-op: actions are always shown. Hook retained for future tips.
    });
  }

  void _onLabelTap() {
    final now = DateTime.now();
    if (_lastDiagTap == null ||
        now.difference(_lastDiagTap!) > _diagnosticsTapWindow) {
      _diagTaps = 0;
    }
    _lastDiagTap = now;
    _diagTaps++;
    if (_diagTaps >= _diagnosticsTapGoal) {
      _diagTaps = 0;
      setState(() => _showDiagnostics = !_showDiagnostics);
    }
  }

  Future<void> _pickExternal(ImageSource source) async {
    if (_handedOff || _pickingExternal || !_session.tryBeginCapture()) {
      return;
    }
    setState(() {});
    _pickingExternal = true;
    await _stopStream();
    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (!mounted) {
        return;
      }
      if (photo == null) {
        _session.retake();
        setState(() {});
        await _startStream();
        return;
      }
      _manualTimer?.cancel();
      final file = File(photo.path);
      _session.completeWithFile(file, requireConfirm: widget.requireConfirm);
      if (!widget.requireConfirm) {
        _handedOff = true;
        widget.onCaptured(file);
      }
      setState(() {});
    } catch (e, st) {
      debugPrint('$_logTag image_picker($source) failed: $e\n$st');
      if (!mounted) {
        return;
      }
      _session.fail(e);
      setState(() {});
      await _startStream();
    } finally {
      _pickingExternal = false;
    }
  }

  /// Shared capture path for auto-capture and the manual shutter.
  Future<void> _capture() async {
    if (_handedOff || !_session.tryBeginCapture()) {
      return;
    }
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      _session.fail('camera_not_ready');
      if (mounted) {
        setState(() {});
      }
      return;
    }

    setState(() {});
    _manualTimer?.cancel();

    try {
      // Must stop the image stream before takePicture on many Android devices.
      await _stopStream();
      final settle = widget.streamStopSettle;
      if (settle > Duration.zero) {
        await Future<void>.delayed(settle);
      }
      final shot = await controller.takePicture();
      if (!mounted) {
        return;
      }
      final file = File(shot.path);
      _session.completeWithFile(file, requireConfirm: widget.requireConfirm);
      if (!widget.requireConfirm) {
        _handedOff = true;
        widget.onCaptured(file);
      }
      setState(() {});
    } catch (e, st) {
      debugPrint('$_logTag takePicture failed: $e\n$st');
      if (!mounted) {
        return;
      }
      _session.fail(e);
      _goodSince = null;
      _goodFrames = 0;
      setState(() {});
      await _startStream();
    }
  }

  void _confirmPreview() {
    final file = _session.confirmPreview();
    if (file == null) {
      return;
    }
    _handedOff = true;
    setState(() {});
    widget.onCaptured(file);
  }

  Future<void> _retakePreview() async {
    _session.retake();
    if (mounted) {
      setState(() {});
    }
    await _startStream();
  }

  void _clearCaptureError() {
    _session.clearError();
    if (mounted) {
      setState(() {});
    }
    unawaited(_startStream());
  }

  /// Restart live detection after the parent finishes a scan cycle.
  Future<void> resetAndResume() async {
    _handedOff = false;
    _session.retake();
    _session.clearError();
    _goodSince = null;
    _goodFrames = 0;
    _wasTooDark = false;
    _failReason = null;
    _hasEvaluated = false;
    _darkSince = null;
    _fillLight = false;
    _fillLightShown = false;
    _armManualTimer();
    if (mounted) {
      setState(() {});
    }
    await _startStream();
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final controller = _controller;
    final camera = _frontCamera;
    if (controller == null || camera == null) {
      return null;
    }

    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      var compensation =
          _orientations[controller.value.deviceOrientation];
      if (compensation == null) {
        return null;
      }
      if (camera.lensDirection == CameraLensDirection.front) {
        compensation = (sensorOrientation + compensation) % 360;
      } else {
        compensation = (sensorOrientation - compensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(compensation);
    }
    if (rotation == null) {
      return null;
    }
    _rotation = rotation;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    Uint8List bytes;
    InputImageFormat imageFormat;
    int bytesPerRow = image.planes.first.bytesPerRow;

    if (Platform.isAndroid) {
      if (image.format.group == ImageFormatGroup.nv21 &&
          image.planes.length == 1) {
        bytes = image.planes.first.bytes;
        imageFormat = InputImageFormat.nv21;
      } else if (format == InputImageFormat.nv21 &&
          image.planes.length == 1) {
        bytes = image.planes.first.bytes;
        imageFormat = InputImageFormat.nv21;
      } else {
        // CameraX may expose YUV_420_888 — convert to NV21.
        bytes = _yuv420ToNv21(image);
        imageFormat = InputImageFormat.nv21;
        bytesPerRow = image.width;
      }
    } else {
      if (format != InputImageFormat.bgra8888 || image.planes.length != 1) {
        return null;
      }
      bytes = image.planes.first.bytes;
      imageFormat = InputImageFormat.bgra8888;
    }

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: imageFormat,
        bytesPerRow: bytesPerRow,
      ),
    );
  }

  Uint8List _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final ySize = width * height;
    final out = Uint8List(ySize + (width * height ~/ 2));

    var outIndex = 0;
    for (var row = 0; row < height; row++) {
      final rowStart = row * yPlane.bytesPerRow;
      out.setRange(
        outIndex,
        outIndex + width,
        yPlane.bytes,
        rowStart,
      );
      outIndex += width;
    }

    final uvHeight = height ~/ 2;
    final uvWidth = width ~/ 2;
    final vRowStride = vPlane.bytesPerRow;
    final uRowStride = uPlane.bytesPerRow;
    final vPixelStride = vPlane.bytesPerPixel ?? 1;
    final uPixelStride = uPlane.bytesPerPixel ?? 1;

    for (var row = 0; row < uvHeight; row++) {
      for (var col = 0; col < uvWidth; col++) {
        final vIndex = row * vRowStride + col * vPixelStride;
        final uIndex = row * uRowStride + col * uPixelStride;
        out[outIndex++] = vPlane.bytes[vIndex];
        out[outIndex++] = uPlane.bytes[uIndex];
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(SeraColors.radiusLg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Small label; 7 quick taps toggles the hidden diagnostics overlay.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onLabelTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: 4,
                end: SeraColors.spacingLg,
              ),
              child: Text(
                l10n.faceScanLiveLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: SeraColors.textSecondary,
                    ),
              ),
            ),
          ),
        ),
        AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SeraColors.blushPinkLight.withValues(alpha: 0.45),
              borderRadius: radius,
              border: _fillLightShown
                  ? Border.all(color: Colors.white, width: 10)
                  : Border.all(
                      color: SeraColors.blushPink.withValues(alpha: 0.5),
                    ),
              boxShadow: _fillLightShown
                  ? [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.9),
                        blurRadius: 28,
                        spreadRadius: 6,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildPreview(),
                  if (!_initializing && _error == null)
                    IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _scanLine,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _ScanLinePainter(
                              progress: _scanLine.value,
                              pink: SeraColors.primaryPink
                                  .withValues(alpha: 0.55),
                              sage: SeraColors.sageGreen
                                  .withValues(alpha: 0.45),
                            ),
                          );
                        },
                      ),
                    ),
                  if (!_initializing && _error == null)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _FaceGuidePainter(
                          color: SeraColors.sageGreen.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  if (_session.isCapturing)
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.28),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: SeraColors.blushPinkDeep,
                            ),
                            const SizedBox(height: SeraColors.spacingMd),
                            Text(
                              l10n.faceScanCapturing,
                              style: const TextStyle(
                                color: SeraColors.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_session.hasPreview && _session.previewFile != null)
                    _PreviewConfirmOverlay(
                      file: _session.previewFile!,
                      onRetake: () => unawaited(_retakePreview()),
                      onUsePhoto: _confirmPreview,
                    ),
                  if (_showDiagnostics)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: IgnorePointer(
                        child: ValueListenableBuilder<_GateDiagnostics?>(
                          valueListenable: _diagnostics,
                          builder: (context, diag, _) =>
                              _DiagnosticsOverlay(diag: diag),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: SeraColors.spacingSm),
        // Keep shutter mounted while capturing so a second tap is ignored by
        // LiveFaceCaptureSession.tryBeginCapture (not removed from the tree).
        if (!_handedOff && !_session.hasPreview) ..._buildTipAndActions(l10n),
      ],
    );
  }

  /// Light tip is shown ONLY for [FaceCaptureFailReason.tooDark].
  _TipSpec _tipFor(FaceCaptureFailReason? reason, AppLocalizations l10n) {
    if (!_hasEvaluated || reason == null) {
      return _TipSpec(Icons.face_retouching_natural, l10n.faceScanLiveHint);
    }
    switch (reason) {
      case FaceCaptureFailReason.noFace:
        return _TipSpec(Icons.face_retouching_natural, l10n.faceScanTipNoFace);
      case FaceCaptureFailReason.multipleFaces:
        return _TipSpec(Icons.groups_outlined, l10n.faceScanTipMultipleFaces);
      case FaceCaptureFailReason.notCentered:
        return _TipSpec(
          Icons.center_focus_strong_outlined,
          l10n.faceScanTipNotCentered,
        );
      case FaceCaptureFailReason.tooSmall:
        return _TipSpec(Icons.zoom_in, l10n.faceScanTipTooSmall);
      case FaceCaptureFailReason.tooLarge:
        return _TipSpec(Icons.zoom_out, l10n.faceScanTipTooLarge);
      case FaceCaptureFailReason.badAngle:
        return _TipSpec(Icons.screen_rotation_alt, l10n.faceScanTipBadAngle);
      case FaceCaptureFailReason.tooDark:
        return _TipSpec(
          Icons.wb_sunny_outlined,
          _fillLightShown
              ? l10n.faceScanFillLightTip
              : l10n.faceScanLightingTip,
          emphasize: true,
        );
      case FaceCaptureFailReason.tooBright:
        return _TipSpec(
          Icons.light_mode_outlined,
          l10n.faceScanTipTooBright,
          emphasize: true,
        );
    }
  }

  List<Widget> _buildTipAndActions(AppLocalizations l10n) {
    final widgets = <Widget>[];
    if (_session.hasError) {
      widgets.add(
        _TipBanner(
          icon: Icons.error_outline,
          text: l10n.faceScanCaptureFailed,
          emphasize: true,
        ),
      );
      widgets.add(const SizedBox(height: SeraColors.spacingSm));
      widgets.add(
        FilledButton.icon(
          key: CiloriaLiveFaceScan.tryAgainKey,
          onPressed: _clearCaptureError,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.faceScanTryAgain),
        ),
      );
    } else if (_error == null) {
      final tip = _tipFor(_failReason, l10n);
      widgets.add(
        _TipBanner(icon: tip.icon, text: tip.text, emphasize: tip.emphasize),
      );
    }

    // Always-visible manual shutter once the camera is ready (min 48dp).
    final cameraReady =
        !_initializing && _error == null && _controller != null;
    if (cameraReady && !_session.hasError) {
      widgets.add(const SizedBox(height: SeraColors.spacingSm));
      widgets.add(
        Semantics(
          button: true,
          label: l10n.faceScanCaptureNowSemantics,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: FilledButton.icon(
              key: CiloriaLiveFaceScan.shutterKey,
              onPressed:
                  widget.enabled && !_session.isCapturing ? _capture : null,
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(l10n.faceScanCaptureNow),
            ),
          ),
        ),
      );
    }

    widgets.add(const SizedBox(height: SeraColors.spacingSm));
    widgets.add(
      TextButton.icon(
        key: CiloriaLiveFaceScan.phoneCameraKey,
        onPressed: widget.enabled
            ? () => unawaited(_pickExternal(ImageSource.camera))
            : null,
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(l10n.faceScanUsePhoneCamera),
      ),
    );
    widgets.add(
      TextButton.icon(
        key: CiloriaLiveFaceScan.galleryKey,
        onPressed: widget.enabled
            ? () => unawaited(_pickExternal(ImageSource.gallery))
            : null,
        icon: const Icon(Icons.photo_library_outlined),
        label: Text(l10n.faceScanChooseGallery),
      ),
    );
    return widgets;
  }

  Widget _buildPreview() {
    if (_initializing) {
      return const Center(
        child: CircularProgressIndicator(color: SeraColors.blushPinkDeep),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.videocam_off_outlined,
              size: 48,
              color: SeraColors.warningRedText,
            ),
            const SizedBox(height: SeraColors.spacingSm),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textSecondary,
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            OutlinedButton(
              onPressed: _bootstrap,
              child: Text(context.l10n.homeRetry),
            ),
          ],
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: controller.value.previewSize?.height ?? 1,
        height: controller.value.previewSize?.width ?? 1,
        child: CameraPreview(controller),
      ),
    );
  }
}

class _PreviewConfirmOverlay extends StatelessWidget {
  const _PreviewConfirmOverlay({
    required this.file,
    required this.onRetake,
    required this.onUsePhoto,
  });

  final File file;
  final VoidCallback onRetake;
  final VoidCallback onUsePhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(SeraColors.spacingMd),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const ColoredBox(
                      color: Colors.black26,
                      child: Center(
                        child: Icon(Icons.image_outlined, color: Colors.white70),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  key: CiloriaLiveFaceScan.retakeKey,
                  onPressed: onRetake,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.faceScanRetakePhoto),
                ),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton.icon(
                  key: CiloriaLiveFaceScan.usePhotoKey,
                  onPressed: onUsePhoto,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.check),
                  label: Text(l10n.faceScanUseThisPhoto),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipSpec {
  const _TipSpec(this.icon, this.text, {this.emphasize = false});

  final IconData icon;
  final String text;
  final bool emphasize;
}

class _GateDiagnostics {
  const _GateDiagnostics({
    required this.metrics,
    required this.reason,
    required this.goodFrames,
    required this.wasTooDark,
    required this.fillLight,
  });

  final FaceCaptureMetrics metrics;
  final FaceCaptureFailReason? reason;
  final int goodFrames;
  final bool wasTooDark;
  final bool fillLight;
}

class _DiagnosticsOverlay extends StatelessWidget {
  const _DiagnosticsOverlay({required this.diag});

  final _GateDiagnostics? diag;

  @override
  Widget build(BuildContext context) {
    final d = diag;
    final m = d?.metrics;
    final lines = d == null || m == null
        ? <String>['waiting for frames…']
        : <String>[
            'brightness: ${m.faceBrightness.toStringAsFixed(1)}'
                '${d.wasTooDark ? ' (wasTooDark)' : ''}',
            'faces: ${m.faceCount}',
            'size w/h: ${m.faceWidthRatio.toStringAsFixed(2)} / '
                '${m.faceHeightRatio.toStringAsFixed(2)}',
            'center x/y: ${m.centerX.toStringAsFixed(2)} / '
                '${m.centerY.toStringAsFixed(2)}',
            'yaw/pitch/roll: ${m.yawAbs.toStringAsFixed(0)} / '
                '${m.pitchAbs.toStringAsFixed(0)} / '
                '${m.rollAbs.toStringAsFixed(0)}',
            'gate: ${d.reason?.name ?? 'PASS'}',
            'good frames: ${d.goodFrames}',
            if (d.fillLight) 'fill light: on',
          ];
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        lines.join('\n'),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          height: 1.3,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner({
    required this.icon,
    required this.text,
    this.emphasize = false,
  });

  final IconData icon;
  final String text;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SeraColors.spacingMd,
        vertical: SeraColors.spacingSm + 2,
      ),
      decoration: BoxDecoration(
        color: emphasize
            ? SeraColors.morningAccent.withValues(alpha: 0.85)
            : SeraColors.sageGreenLight.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        border: Border.all(
          color: emphasize
              ? SeraColors.warmOrange.withValues(alpha: 0.45)
              : SeraColors.sageGreen.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: emphasize
                ? SeraColors.warmOrange
                : SeraColors.sageGreenDeep,
          ),
          const SizedBox(width: SeraColors.spacingSm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SeraColors.textBody,
                    fontWeight:
                        emphasize ? FontWeight.w600 : FontWeight.w500,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanLinePainter extends CustomPainter {
  _ScanLinePainter({
    required this.progress,
    required this.pink,
    required this.sage,
  });

  final double progress;
  final Color pink;
  final Color sage;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * (0.08 + progress * 0.84);
    final rect = Rect.fromLTWH(0, y - 18, size.width, 36);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          pink.withValues(alpha: 0),
          pink,
          sage,
          sage.withValues(alpha: 0),
        ],
        stops: const [0, 0.35, 0.65, 1],
      ).createShader(rect);
    canvas.drawRect(rect, paint);

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          pink.withValues(alpha: 0),
          pink.withValues(alpha: 0.9),
          sage.withValues(alpha: 0.85),
          sage.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, y - 1.5, size.width, 3));
    canvas.drawRect(Rect.fromLTWH(16, y - 1.2, size.width - 32, 2.4), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _FaceGuidePainter extends CustomPainter {
  _FaceGuidePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: size.width * 0.62,
      height: size.height * 0.52,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;
    canvas.drawOval(oval, paint);

    // Soft corner ticks for framing.
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.85);
    const arm = 16.0;
    final corners = [
      oval.topLeft,
      oval.topRight,
      oval.bottomLeft,
      oval.bottomRight,
    ];
    for (final c in corners) {
      final dx = c.dx < size.width / 2 ? 1.0 : -1.0;
      final dy = c.dy < size.height / 2 ? 1.0 : -1.0;
      canvas.drawLine(c, Offset(c.dx + dx * arm, c.dy), tick);
      canvas.drawLine(c, Offset(c.dx, c.dy + dy * arm), tick);
    }
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
