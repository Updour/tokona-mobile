import 'dart:ui';
import 'package:flutter/material.dart';

class CoachMarkPainter extends CustomPainter {
  final Rect spotlightRect;
  final Offset tooltipAnchor;
  final double pulseValue;
  final double lineProgress;
  final Color accentColor;

  CoachMarkPainter({
    required this.spotlightRect,
    required this.tooltipAnchor,
    required this.pulseValue,
    required this.lineProgress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final rRect = RRect.fromRectAndRadius(spotlightRect, const Radius.circular(16));
    final holePath = Path()..addRRect(rRect);
    final overlayPath = Path.combine(PathOperation.difference, fullPath, holePath);

    canvas.drawPath(overlayPath, Paint()..color = Colors.black.withValues(alpha: 0.72));

    // Pulsing spotlight border
    final pulseSpread = 3.0 + (pulseValue * 5.0);
    final pulseRect = RRect.fromRectAndRadius(spotlightRect.inflate(pulseSpread), const Radius.circular(20));
    canvas.drawRRect(
      pulseRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = accentColor.withValues(alpha: 0.55 - (pulseValue * 0.35)),
    );

    canvas.drawRRect(
      rRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    // Animated connector line from spotlight edge to tooltip card
    if (lineProgress > 0.01) {
      final isCardBelow = tooltipAnchor.dy >= spotlightRect.center.dy;
      final start = Offset(
        spotlightRect.center.dx.clamp(28.0, size.width - 28.0),
        isCardBelow ? spotlightRect.bottom + 2 : spotlightRect.top - 2,
      );
      final end = Offset(start.dx, tooltipAnchor.dy);
      final currentEnd = Offset.lerp(start, end, lineProgress)!;

      final linePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, currentEnd, linePaint);

      // Anchor dots
      canvas.drawCircle(start, 4.0, Paint()..color = accentColor);
      canvas.drawCircle(start, 4.0, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white);
      if (lineProgress > 0.85) {
        canvas.drawCircle(currentEnd, 3.5, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CoachMarkPainter old) =>
      old.spotlightRect != spotlightRect ||
      old.tooltipAnchor != tooltipAnchor ||
      old.pulseValue != pulseValue ||
      old.lineProgress != lineProgress;
}
