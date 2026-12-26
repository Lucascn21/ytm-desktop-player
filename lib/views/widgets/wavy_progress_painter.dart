import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints a Material 3 Expressive linear wavy progress bar using verified baseline tokens:
/// thickness 4dp, amplitude 3dp, wavelength 40dp, track gap 4dp, stop indicator 4dp.
class WavyProgressPainter extends CustomPainter {
  static const double trackThickness = 4.0;
  static const double maxWaveAmplitude = 3.0;
  static const double waveLength = 40.0;
  static const double trackGap = 4.0;
  static const double stopIndicatorSize = 4.0;
  static const double handleWidth = 4.0;
  static const double handleHeight = 16.0;

  final double progress;
  final double phase;
  final double amplitudeFactor;
  final bool isDragging;
  final Color activeColor;
  final Color inactiveColor;
  final Color handleColor;

  const WavyProgressPainter({
    required this.progress,
    required this.phase,
    required this.amplitudeFactor,
    required this.isDragging,
    required this.activeColor,
    required this.inactiveColor,
    required this.handleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final horizontalInset = handleWidth / 2 + 2.0;
    final usableWidth = math.max(0.0, size.width - horizontalInset * 2);
    final startX = horizontalInset;
    final endX = startX + usableWidth;
    final clampedProgress = progress.clamp(0.0, 1.0);
    final activeEndX = startX + usableWidth * clampedProgress;

    final trackPaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Inactive flat track separated by the M3E track gap from the handle.
    final inactiveStartX = activeEndX + handleWidth / 2 + trackGap;
    if (inactiveStartX < endX) {
      canvas.drawLine(Offset(inactiveStartX, centerY), Offset(endX, centerY), trackPaint);
    }

    // Stop indicator dot at the end of the inactive track.
    if (clampedProgress < 0.99) {
      final stopPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(endX, centerY), stopIndicatorSize / 2, stopPaint);
    }

    // Active wavy (or flat when paused/dragging) track.
    final activePaint = Paint()
      ..color = activeColor
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final activeStopX = activeEndX - handleWidth / 2 - (clampedProgress > 0.02 ? trackGap : 0.0);
    if (activeStopX > startX) {
      final amp = maxWaveAmplitude * amplitudeFactor.clamp(0.0, 1.0);
      if (amp < 0.1) {
        canvas.drawLine(Offset(startX, centerY), Offset(activeStopX, centerY), activePaint);
      } else {
        final path = Path();
        const step = 4.0;
        for (double x = startX; x <= activeStopX; x += step) {
          final dx = x - startX;
          final y = centerY + amp * math.sin((dx / waveLength) * 2 * math.pi - phase);
          if (x == startX) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        final finalY = centerY + amp * math.sin(((activeStopX - startX) / waveLength) * 2 * math.pi - phase);
        path.lineTo(activeStopX, finalY);
        canvas.drawPath(path, activePaint);
      }
    }

    // M3E vertical rounded handle.
    final effectiveHandleWidth = isDragging ? 2.5 : handleWidth;
    final effectiveHandleHeight = isDragging ? 20.0 : handleHeight;
    final handleRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(activeEndX, centerY),
        width: effectiveHandleWidth,
        height: effectiveHandleHeight,
      ),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(handleRect, Paint()..color = handleColor);
  }

  @override
  bool shouldRepaint(covariant WavyProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.phase != phase ||
        oldDelegate.amplitudeFactor != amplitudeFactor ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.handleColor != handleColor;
  }
}
