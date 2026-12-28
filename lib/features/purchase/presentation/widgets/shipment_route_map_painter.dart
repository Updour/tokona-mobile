import 'package:flutter/material.dart';

class RouteWaypoint {
  final String label;
  final String? time;
  final bool reached;
  final bool isCurrent;

  const RouteWaypoint({
    required this.label,
    this.time,
    required this.reached,
    this.isCurrent = false,
  });
}

class ShipmentRouteMapPainter extends CustomPainter {
  final bool isDark;
  final bool isDelivered;
  final double progress;
  final List<RouteWaypoint> waypoints;
  final bool showLabels;

  ShipmentRouteMapPainter({
    required this.isDark,
    required this.isDelivered,
    required this.progress,
    required this.waypoints,
    this.showLabels = true,
  });

  static Path buildRoutePath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.12, h * 0.72)
      ..cubicTo(w * 0.28, h * 0.20, w * 0.44, h * 0.80, w * 0.62, h * 0.40)
      ..cubicTo(w * 0.74, h * 0.16, w * 0.82, h * 0.36, w * 0.88, h * 0.28);
  }

  static Offset pointAt(Size size, double t) {
    final path = buildRoutePath(size);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return Offset(size.width * 0.5, size.height * 0.5);
    final metric = metrics.first;
    final tangent = metric.getTangentForOffset(metric.length * t.clamp(0.0, 1.0));
    return tangent?.position ?? Offset(size.width * 0.5, size.height * 0.5);
  }

  static double angleAt(Size size, double t) {
    final path = buildRoutePath(size);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return 0;
    final metric = metrics.first;
    final tangent = metric.getTangentForOffset(metric.length * t.clamp(0.0, 1.0));
    return tangent?.angle ?? 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    _drawMapBackdrop(canvas, size);
    _drawRoads(canvas, size);
    _drawRoute(canvas, size);
    _drawWaypoints(canvas, size);
  }

  void _drawMapBackdrop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = isDark ? const Color(0xFF0B1220) : const Color(0xFFEAF2EE),
    );

    final parkPaint = Paint()..color = isDark ? const Color(0xFF102824) : const Color(0xFFCEEBD7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.03, h * 0.08, w * 0.28, h * 0.34), const Radius.circular(18)),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.65, h * 0.54, w * 0.30, h * 0.36), const Radius.circular(20)),
      parkPaint,
    );

    final river = Path()
      ..moveTo(0, h * 0.54)
      ..quadraticBezierTo(w * 0.26, h * 0.38, w * 0.48, h * 0.62)
      ..quadraticBezierTo(w * 0.72, h * 0.88, w, h * 0.46);
    canvas.drawPath(
      river,
      Paint()
        ..color = isDark ? const Color(0xFF122C44) : const Color(0xFFBFDBFE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round,
    );

    final blockPaint = Paint()..color = isDark ? const Color(0xFF152135) : const Color(0xFFDDE7E2);
    for (final rect in [
      Rect.fromLTWH(w * 0.35, h * 0.08, w * 0.11, h * 0.18),
      Rect.fromLTWH(w * 0.49, h * 0.12, w * 0.09, h * 0.14),
      Rect.fromLTWH(w * 0.14, h * 0.66, w * 0.12, h * 0.20),
      Rect.fromLTWH(w * 0.38, h * 0.72, w * 0.14, h * 0.16),
      Rect.fromLTWH(w * 0.78, h * 0.10, w * 0.14, h * 0.16),
      Rect.fromLTWH(w * 0.04, h * 0.56, w * 0.09, h * 0.14),
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), blockPaint);
    }
  }

  void _drawRoads(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final majorRoad = Paint()
      ..color = isDark ? const Color(0xFF1E2D45) : Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;
    final minorRoad = Paint()
      ..color = isDark ? const Color(0xFF162236) : Colors.white.withValues(alpha: 0.50)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (final y in [0.22, 0.48, 0.76]) {
      canvas.drawLine(Offset(0, h * y), Offset(w, h * (y + 0.03)), majorRoad);
    }
    for (final x in [0.18, 0.38, 0.58, 0.78]) {
      canvas.drawLine(Offset(w * x, 0), Offset(w * (x - 0.05), h), majorRoad);
    }
    for (final y in [0.12, 0.35, 0.62, 0.88]) {
      canvas.drawLine(Offset(0, h * y), Offset(w, h * (y - 0.02)), minorRoad);
    }
  }

  void _drawRoute(Canvas canvas, Size size) {
    final fullPath = buildRoutePath(size);
    final metrics = fullPath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final total = metric.length;

    final pendingPaint = Paint()
      ..color = isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    double dist = 0;
    while (dist < total) {
      canvas.drawPath(metric.extractPath(dist, (dist + 7.0).clamp(0.0, total)), pendingPaint);
      dist += 13.0;
    }

    final activeLen = total * progress.clamp(0.0, 1.0);
    if (activeLen > 1) {
      final activeColor = isDelivered ? const Color(0xFF10B981) : const Color(0xFF0EA5E9);
      final activePath = metric.extractPath(0, activeLen);
      canvas.drawPath(
        activePath,
        Paint()
          ..color = activeColor.withValues(alpha: 0.28)
          ..strokeWidth = 9.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        activePath,
        Paint()
          ..color = activeColor
          ..strokeWidth = 4.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawWaypoints(Canvas canvas, Size size) {
    if (waypoints.isEmpty) return;
    final count = waypoints.length;
    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final pos = pointAt(size, t);
      final wp = waypoints[i];
      final isEnd = i == 0 || i == count - 1;
      final color = wp.reached
          ? (isDelivered ? const Color(0xFF10B981) : const Color(0xFF0284C7))
          : (isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8));

      canvas.drawCircle(pos, isEnd ? 8.5 : 5.5, Paint()..color = isDark ? const Color(0xFF0F172A) : Colors.white);
      canvas.drawCircle(pos, isEnd ? 5.5 : 3.5, Paint()..color = color);

      if (showLabels && (isEnd || wp.isCurrent)) {
        final raw = wp.label.length > 16 ? '${wp.label.substring(0, 15)}…' : wp.label;
        final tp = TextPainter(
          text: TextSpan(
            text: raw,
            style: TextStyle(
              fontSize: isEnd ? 9.5 : 9.0,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final pillW = tp.width + 10;
        final pillH = tp.height + 5;
        final dy = (i == 0 || pos.dy > size.height * 0.55) ? pos.dy - pillH - 12 : pos.dy + 12;
        final dx = (pos.dx - pillW / 2).clamp(4.0, size.width - pillW - 4);
        final rect = RRect.fromRectAndRadius(Rect.fromLTWH(dx, dy, pillW, pillH), const Radius.circular(6));

        canvas.drawRRect(rect, Paint()..color = (isDark ? const Color(0xFF0F172A) : Colors.white).withValues(alpha: 0.90));
        canvas.drawRRect(
          rect,
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        tp.paint(canvas, Offset(dx + 5, dy + 2.5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant ShipmentRouteMapPainter old) =>
      old.progress != progress || old.isDark != isDark || old.isDelivered != isDelivered || old.waypoints != waypoints || old.showLabels != showLabels;
}
