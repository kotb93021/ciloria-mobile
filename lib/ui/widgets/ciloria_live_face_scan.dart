import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';
/// Reusable live face-scan capture: front camera + ML Kit face detection,
/// brand scan-line overlay, and auto-capture when the face is centered & stable.
///
/// Used by face skin scan today; designed for reuse (e.g. skin-type detection).
class CiloriaLiveFaceScan extends StatefulWidget {
  const CiloriaLiveFaceScan({
    super.key,
    required this.onCaptured,
    this.enabled = true,
    this.aspectRatio = 3 / 4,
    this.stableDuration = const Duration(milliseconds: 1500),
    this.tipAfter = const Duration(seconds: 8),
    this.borderRadius,
  });

  /// Called once with a JPEG/PNG file from the front camera.
  final ValueChanged<File> onCaptured;

  /// When false, preview may stay but detection/capture pause.
  final bool enabled;

  final double aspectRatio;
  final Duration stableDuration;
  final Duration tipAfter;
  final BorderRadius? borderRadius;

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
  bool _capturing = false;
  bool _didCapture = false;
  bool _showLightingTip = false;

  DateTime? _goodSince;
  Timer? _tipTimer;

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
    } else if (!oldWidget.enabled && widget.enabled && !_didCapture) {
      unawaited(_startStream());
    }
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _scanLine.dispose();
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

      _detector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.fast,
          enableTracking: true,
          minFaceSize: 0.18,
        ),
      );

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
      _tipTimer?.cancel();
      _tipTimer = Timer(widget.tipAfter, () {
        if (!mounted || _didCapture || _capturing) {
          return;
        }
        setState(() => _showLightingTip = true);
      });

      setState(() => _initializing = false);
      if (widget.enabled) {
        await _startStream();
      }
    } on CameraException catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _initializing = false;
        _error = context.l10n.faceScanCameraError;
      });
    } catch (_) {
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
        _didCapture ||
        !widget.enabled) {
      return;
    }
    try {
      await controller.startImageStream(_onCameraImage);
    } catch (_) {}
  }

  Future<void> _stopStream() async {
    final controller = _controller;
    if (controller == null || !controller.value.isStreamingImages) {
      return;
    }
    try {
      await controller.stopImageStream();
    } catch (_) {}
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (!widget.enabled ||
        _busyFrame ||
        _capturing ||
        _didCapture ||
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
      if (!mounted || _capturing || _didCapture) {
        return;
      }
      final ok = _isFaceReady(faces, image);
      final now = DateTime.now();
      if (ok) {
        _goodSince ??= now;
        final held = now.difference(_goodSince!);
        if (held >= widget.stableDuration) {
          await _autoCapture();
        }
      } else {
        _goodSince = null;
      }
    } catch (_) {
      // Keep streaming; transient ML Kit / format glitches are expected.
    } finally {
      _busyFrame = false;
    }
  }

  bool _isFaceReady(List<Face> faces, CameraImage image) {
    if (faces.length != 1) {
      return false;
    }
    final face = faces.first;
    final w = image.width.toDouble();
    final h = image.height.toDouble();
    if (w <= 0 || h <= 0) {
      return false;
    }

    final box = face.boundingBox;
    final cx = box.center.dx / w;
    final cy = box.center.dy / h;
    final faceW = box.width / w;
    final faceH = box.height / h;

    final centered =
        (cx - 0.5).abs() <= 0.18 && (cy - 0.48).abs() <= 0.22;
    final sized = faceW >= 0.26 && faceW <= 0.78 && faceH >= 0.28;
    final yaw = face.headEulerAngleY?.abs() ?? 0;
    final roll = face.headEulerAngleZ?.abs() ?? 0;
    final pitchedOk = (face.headEulerAngleX?.abs() ?? 0) <= 18;
    final angledOk = yaw <= 16 && roll <= 14;

    return centered && sized && angledOk && pitchedOk;
  }

  Future<void> _autoCapture() async {
    if (_capturing || _didCapture) {
      return;
    }
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    setState(() => _capturing = true);
    _tipTimer?.cancel();

    try {
      await _stopStream();
      // Brief settle so takePicture is reliable after stream stop.
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final shot = await controller.takePicture();
      if (!mounted) {
        return;
      }
      _didCapture = true;
      widget.onCaptured(File(shot.path));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _capturing = false;
        _goodSince = null;
      });
      await _startStream();
    }
  }

  /// Restart live detection after the parent finishes a scan cycle.
  Future<void> resetAndResume() async {
    _didCapture = false;
    _capturing = false;
    _goodSince = null;
    _showLightingTip = false;
    _tipTimer?.cancel();
    _tipTimer = Timer(widget.tipAfter, () {
      if (!mounted || _didCapture || _capturing) {
        return;
      }
      setState(() => _showLightingTip = true);
    });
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
        AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SeraColors.blushPinkLight.withValues(alpha: 0.45),
              borderRadius: radius,
              border: Border.all(
                color: SeraColors.blushPink.withValues(alpha: 0.5),
              ),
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
                  if (_capturing)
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
                              l10n.faceScanAnalyzing,
                              style: const TextStyle(
                                color: SeraColors.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: SeraColors.spacingSm),
        if (_showLightingTip && !_didCapture && !_capturing)
          _TipBanner(
            icon: Icons.wb_sunny_outlined,
            text: l10n.faceScanLightingTip,
            emphasize: true,
          )
        else if (!_didCapture && !_capturing && _error == null)
          _TipBanner(
            icon: Icons.face_retouching_natural,
            text: l10n.faceScanLiveHint,
          ),
      ],
    );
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
