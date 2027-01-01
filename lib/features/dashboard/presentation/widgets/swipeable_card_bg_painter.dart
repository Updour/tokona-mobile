import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class SwipeableCardBgPainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final HeroChartStyle style;
  final double pulse;
  final double drawProgress;

  const SwipeableCardBgPainter({
    required this.data,
    required this.color,
    required this.style,
    required this.pulse,
    required this.drawProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintSheen(canvas, size);

    final pts = data.length >= 2 ? data : [1.0, 2.2, 1.8, 3.0, 2.6, 3.6];
    final maxVal = pts.reduce((a, b) => a > b ? a : b);
    final minVal = pts.reduce((a, b) => a < b ? a : b);
    final isFlat = (maxVal - minVal).abs() < 0.001;
    final effectivePts = isFlat ? [0.25, 0.42, 0.35, 0.62, 0.52, 0.78] : pts;
    final eMax = effectivePts.reduce((a, b) => a > b ? a : b);
    final eMin = effectivePts.reduce((a, b) => a < b ? a : b);
    final range = (eMax - eMin) == 0 ? 1.0 : (eMax - eMin);

    if (style == HeroChartStyle.bar) {
      _paintBars(canvas, size, effectivePts, eMin, range);
      return;
    }

    _paintLineOrWave(canvas, size, effectivePts, eMin, range);
  }

  void _paintSheen(Canvas canvas, Size size) {
    final sweep = (pulse * 1.8) - 0.4;
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(sweep - 0.5, -1.0),
        end: Alignment(sweep + 0.5, 1.0),
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.07),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), sheenPaint);
  }

  void _paintBars(Canvas canvas, Size size, List<double> pts, double eMin, double range) {
    final count = pts.length;
    final barW = (size.width / (count * 2.1)).clamp(8.0, 22.0);
    final gap = (size.width - (count * barW)) / (count + 1);
    final phase = pulse * 2 * math.pi;

    for (int i = 0; i < count; i++) {
      final wave = 0.06 * math.sin(phase - i * 0.7);
      final norm = (((pts[i] - eMin) / range) + wave).clamp(0.14, 1.0);
      final h = norm * (size.height * 0.46) * drawProgress;
      final left = gap + i * (barW + gap);
      final highlight = (0.5 + 0.5 * math.sin(phase - i * 0.7)) * 0.08;
      final paint = Paint()..color = color.withValues(alpha: 0.12 + highlight);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - h, barW, h),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  void _paintLineOrWave(Canvas canvas, Size size, List<double> pts, double eMin, double range) {
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * drawProgress.clamp(0.0, 1.0), size.height));

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (pts.length - 1);
    final topPad = style == HeroChartStyle.wave ? 0.50 : 0.44;
    final phase = pulse * 2 * math.pi;

    final offsets = <Offset>[];
    for (int i = 0; i < pts.length; i++) {
      final normalizedY = (pts[i] - eMin) / range;
      final ripple = math.sin(phase + i * 0.95) * 2.4;
      final y = (size.height - (normalizedY * (size.height * topPad)) - 16 + ripple).clamp(18.0, size.height - 8.0);
      final x = i * stepX;
      offsets.add(Offset(x, y));

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prev = offsets[i - 1];
        final midX = prev.dx + (x - prev.dx) / 2;
        path.cubicTo(midX, prev.dy, midX, y, x, y);
        fillPath.cubicTo(midX, prev.dy, midX, y, x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: style == HeroChartStyle.wave ? 0.24 : 0.16), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final glowCenter = (pulse * 1.4 - 0.2).clamp(0.0, 1.0);
    final baseAlpha = style == HeroChartStyle.wave ? 0.28 : 0.36;
    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: baseAlpha),
          color.withValues(alpha: (baseAlpha + 0.42).clamp(0.0, 0.9)),
          color.withValues(alpha: baseAlpha),
        ],
        stops: [
          (glowCenter - 0.18).clamp(0.0, 1.0),
          glowCenter,
          (glowCenter + 0.18).clamp(0.0, 1.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = style == HeroChartStyle.wave ? 2.6 : 2.1
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    if (style == HeroChartStyle.line) {
      final dotPaint = Paint()..color = color.withValues(alpha: 0.45);
      for (int i = 0; i < offsets.length - 1; i++) {
        canvas.drawCircle(offsets[i], 2.3, dotPaint);
      }
    }

    if (offsets.isNotEmpty && drawProgress > 0.92) {
      final last = offsets.last;
      final beat = 0.5 + 0.5 * math.sin(phase * 2);
      canvas.drawCircle(
        Offset(last.dx - 3, last.dy),
        4.0 + beat * 4.5,
        Paint()..color = color.withValues(alpha: 0.26 * (1.0 - beat * 0.5)),
      );
      canvas.drawCircle(
        Offset(last.dx - 3, last.dy),
        2.6,
        Paint()..color = color.withValues(alpha: 0.85),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SwipeableCardBgPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.style != style ||
      oldDelegate.pulse != pulse ||
      oldDelegate.drawProgress != drawProgress;
}
