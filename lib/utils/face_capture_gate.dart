/// Pure face-capture gating for live scan (unit-testable).
///
/// Thresholds are tuned for indoor phone use at night with a front camera.
library;

enum FaceCaptureFailReason {
  noFace,
  multipleFaces,
  notCentered,
  tooSmall,
  tooLarge,
  badAngle,
  tooDark,
  tooBright,
}

class FaceCaptureMetrics {
  const FaceCaptureMetrics({
    required this.faceCount,
    required this.centerX,
    required this.centerY,
    required this.faceWidthRatio,
    required this.faceHeightRatio,
    required this.yawAbs,
    required this.pitchAbs,
    required this.rollAbs,
    required this.faceBrightness,
  });

  final int faceCount;
  final double centerX;
  final double centerY;
  final double faceWidthRatio;
  final double faceHeightRatio;
  final double yawAbs;
  final double pitchAbs;
  final double rollAbs;

  /// 0–255 mean luminance of the face/central region (not full frame).
  final double faceBrightness;
}

class FaceCaptureThresholds {
  const FaceCaptureThresholds({
    this.centerXMaxDelta = 0.22,
    this.centerYMaxDelta = 0.26,
    this.minFaceWidth = 0.22,
    this.maxFaceWidth = 0.85,
    this.minFaceHeight = 0.24,
    this.maxYaw = 22,
    this.maxPitch = 24,
    this.maxRoll = 20,
    this.minBrightness = 28,
    this.maxBrightness = 245,
    /// Hysteresis: brightness must clear this to leave "too dark".
    this.brightnessRecover = 36,
  });

  final double centerXMaxDelta;
  final double centerYMaxDelta;
  final double minFaceWidth;
  final double maxFaceWidth;
  final double minFaceHeight;
  final double maxYaw;
  final double maxPitch;
  final double maxRoll;
  final double minBrightness;
  final double maxBrightness;
  final double brightnessRecover;

  /// Previous production-ish geometry (for report / comparison).
  static const FaceCaptureThresholds legacy = FaceCaptureThresholds(
    centerXMaxDelta: 0.18,
    centerYMaxDelta: 0.22,
    minFaceWidth: 0.26,
    maxFaceWidth: 0.78,
    minFaceHeight: 0.28,
    maxYaw: 16,
    maxPitch: 18,
    maxRoll: 14,
    // Legacy had NO brightness gate (tip was timer-only).
    minBrightness: 0,
    maxBrightness: 255,
    brightnessRecover: 0,
  );

  static const FaceCaptureThresholds current = FaceCaptureThresholds();
}

/// Evaluate gates in priority order. Returns null when ready to capture.
FaceCaptureFailReason? evaluateFaceCaptureGate(
  FaceCaptureMetrics m, {
  FaceCaptureThresholds thresholds = FaceCaptureThresholds.current,
  bool wasTooDark = false,
}) {
  if (m.faceCount <= 0) return FaceCaptureFailReason.noFace;
  if (m.faceCount > 1) return FaceCaptureFailReason.multipleFaces;

  final minB = wasTooDark ? thresholds.brightnessRecover : thresholds.minBrightness;
  if (m.faceBrightness < minB) return FaceCaptureFailReason.tooDark;
  if (m.faceBrightness > thresholds.maxBrightness) {
    return FaceCaptureFailReason.tooBright;
  }

  if ((m.centerX - 0.5).abs() > thresholds.centerXMaxDelta ||
      (m.centerY - 0.48).abs() > thresholds.centerYMaxDelta) {
    return FaceCaptureFailReason.notCentered;
  }
  if (m.faceWidthRatio < thresholds.minFaceWidth ||
      m.faceHeightRatio < thresholds.minFaceHeight) {
    return FaceCaptureFailReason.tooSmall;
  }
  if (m.faceWidthRatio > thresholds.maxFaceWidth) {
    return FaceCaptureFailReason.tooLarge;
  }
  if (m.yawAbs > thresholds.maxYaw ||
      m.pitchAbs > thresholds.maxPitch ||
      m.rollAbs > thresholds.maxRoll) {
    return FaceCaptureFailReason.badAngle;
  }
  return null;
}
