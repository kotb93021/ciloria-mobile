// Face capture gate thresholds — legacy vs current.
//
//                     legacy (no brightness gate)   current
// centerX max |Δ|     0.18                          0.22   (around 0.50)
// centerY max |Δ|     0.22                          0.26   (around 0.48)
// min face width      0.26                          0.22
// max face width      0.78                          0.85
// min face height     0.28                          0.24
// max yaw / pitch     16° / 18°                     22° / 24°
// max roll            14°                           20°
// min brightness      none (0)                      28  (0–255 face luma)
// max brightness      none (255)                    245
// brightness recover  none                          36  (hysteresis when
//                                                        leaving tooDark)
//
// Live widget additionally requires 4 consecutive passing frames.
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/utils/face_capture_gate.dart';

FaceCaptureMetrics _metrics({
  int faceCount = 1,
  double centerX = 0.5,
  double centerY = 0.48,
  double faceWidthRatio = 0.5,
  double faceHeightRatio = 0.55,
  double yawAbs = 5,
  double pitchAbs = 5,
  double rollAbs = 5,
  double faceBrightness = 120,
}) {
  return FaceCaptureMetrics(
    faceCount: faceCount,
    centerX: centerX,
    centerY: centerY,
    faceWidthRatio: faceWidthRatio,
    faceHeightRatio: faceHeightRatio,
    yawAbs: yawAbs,
    pitchAbs: pitchAbs,
    rollAbs: rollAbs,
    faceBrightness: faceBrightness,
  );
}

void main() {
  group('evaluateFaceCaptureGate', () {
    test('passes for a well-framed, well-lit face', () {
      expect(evaluateFaceCaptureGate(_metrics()), isNull);
    });

    test('noFace', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceCount: 0)),
        FaceCaptureFailReason.noFace,
      );
    });

    test('multipleFaces', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceCount: 2)),
        FaceCaptureFailReason.multipleFaces,
      );
    });

    test('tooDark', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceBrightness: 20)),
        FaceCaptureFailReason.tooDark,
      );
    });

    test('tooBright', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceBrightness: 250)),
        FaceCaptureFailReason.tooBright,
      );
    });

    test('notCentered (x and y)', () {
      expect(
        evaluateFaceCaptureGate(_metrics(centerX: 0.8)),
        FaceCaptureFailReason.notCentered,
      );
      expect(
        evaluateFaceCaptureGate(_metrics(centerY: 0.85)),
        FaceCaptureFailReason.notCentered,
      );
    });

    test('tooSmall (width and height)', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceWidthRatio: 0.15)),
        FaceCaptureFailReason.tooSmall,
      );
      expect(
        evaluateFaceCaptureGate(_metrics(faceHeightRatio: 0.15)),
        FaceCaptureFailReason.tooSmall,
      );
    });

    test('tooLarge', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceWidthRatio: 0.9)),
        FaceCaptureFailReason.tooLarge,
      );
    });

    test('badAngle (yaw, pitch, roll)', () {
      expect(
        evaluateFaceCaptureGate(_metrics(yawAbs: 30)),
        FaceCaptureFailReason.badAngle,
      );
      expect(
        evaluateFaceCaptureGate(_metrics(pitchAbs: 30)),
        FaceCaptureFailReason.badAngle,
      );
      expect(
        evaluateFaceCaptureGate(_metrics(rollAbs: 25)),
        FaceCaptureFailReason.badAngle,
      );
    });

    test('priority: noFace/multiple beat everything else', () {
      expect(
        evaluateFaceCaptureGate(_metrics(faceCount: 0, faceBrightness: 0)),
        FaceCaptureFailReason.noFace,
      );
      expect(
        evaluateFaceCaptureGate(_metrics(faceCount: 3, faceBrightness: 0)),
        FaceCaptureFailReason.multipleFaces,
      );
    });

    test('priority: brightness is checked before geometry', () {
      expect(
        evaluateFaceCaptureGate(
          _metrics(faceBrightness: 10, centerX: 0.9, yawAbs: 40),
        ),
        FaceCaptureFailReason.tooDark,
      );
    });

    test('wasTooDark hysteresis requires brightnessRecover (36)', () {
      // 30 passes the fresh min (28) but not the recover threshold (36).
      final m = _metrics(faceBrightness: 30);
      expect(evaluateFaceCaptureGate(m), isNull);
      expect(
        evaluateFaceCaptureGate(m, wasTooDark: true),
        FaceCaptureFailReason.tooDark,
      );
      expect(
        evaluateFaceCaptureGate(
          _metrics(faceBrightness: 40),
          wasTooDark: true,
        ),
        isNull,
      );
    });

    test('current thresholds accept a pose legacy rejected', () {
      // yaw 20 > legacy 16 but <= current 22.
      final m = _metrics(yawAbs: 20);
      expect(
        evaluateFaceCaptureGate(m, thresholds: FaceCaptureThresholds.legacy),
        FaceCaptureFailReason.badAngle,
      );
      expect(evaluateFaceCaptureGate(m), isNull);
    });

    test('legacy has no brightness gate', () {
      expect(
        evaluateFaceCaptureGate(
          _metrics(faceBrightness: 5),
          thresholds: FaceCaptureThresholds.legacy,
        ),
        isNull,
      );
    });
  });
}
