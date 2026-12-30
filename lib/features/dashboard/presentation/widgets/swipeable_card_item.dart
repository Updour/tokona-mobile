import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class SwipeableCardItem extends ConsumerWidget {
  final List<Color> gradient;
  final List<double> sparklineData;
  final IconData icon;
  final String badgeText;
  final Color badgeBg;
  final bool hasLiveDot;
  final String title;
  final String mainValue;
  final String footerLeftLabel;
  final String footerLeftValue;
  final String footerRightLabel;
  final String footerRightValue;
  final VoidCallback onTap;
  final VoidCallback? onBadgeTap;

  const SwipeableCardItem({
    super.key,
    required this.gradient,
    required this.sparklineData,
    required this.icon,
    required this.badgeText,
    required this.badgeBg,
    this.hasLiveDot = false,
    required this.title,
    required this.mainValue,
    required this.footerLeftLabel,
    required this.footerLeftValue,
    required this.footerRightLabel,
    required this.footerRightValue,
    required this.onTap,
    this.onBadgeTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appAppearanceProvider);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: gradient.first.withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 5)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (appearance.heroChartEnabled)
            Positioned.fill(
              child: CustomPaint(
                painter: _CardBgPainter(data: sparklineData, color: Colors.white, style: appearance.heroChartStyle),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 11, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: onBadgeTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasLiveDot) ...[
                                  Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF10B981))),
                                  const SizedBox(width: 4),
                                ],
                                Text(badgeText, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
                                if (onBadgeTap != null) ...[
                                  const SizedBox(width: 2),
                                  const Icon(Icons.arrow_drop_down_rounded, size: 14, color: Colors.white),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Icon(icon, color: Colors.white.withValues(alpha: 0.88), size: 22),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 11, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) => FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(begin: const Offset(0.0, 0.2), end: Offset.zero).animate(animation),
                                child: child,
                              ),
                            ),
                            child: Text(
                              mainValue,
                              key: ValueKey<String>(mainValue),
                              style: const TextStyle(color: Colors.white, fontSize: 20.5, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.20), borderRadius: BorderRadius.circular(9)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Text('$footerLeftLabel: ', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10)),
                                Flexible(
                                  child: Text(
                                    footerLeftValue,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (footerRightLabel.isNotEmpty)
                                  Text('$footerRightLabel: ', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10)),
                                Flexible(
                                  child: Text(
                                    footerRightValue,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBgPainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final HeroChartStyle style;

  _CardBgPainter({required this.data, required this.color, required this.style});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = data.length >= 2 ? data : [1.0, 2.2, 1.8, 3.0, 2.6, 3.6];
    final maxVal = pts.reduce((a, b) => a > b ? a : b);
    final minVal = pts.reduce((a, b) => a < b ? a : b);
    final isFlat = (maxVal - minVal).abs() < 0.001;
    final effectivePts = isFlat ? [0.25, 0.42, 0.35, 0.62, 0.52, 0.78] : pts;
    final eMax = effectivePts.reduce((a, b) => a > b ? a : b);
    final eMin = effectivePts.reduce((a, b) => a < b ? a : b);
    final range = (eMax - eMin) == 0 ? 1.0 : (eMax - eMin);

    if (style == HeroChartStyle.bar) {
      final count = effectivePts.length;
      final barW = (size.width / (count * 2.1)).clamp(8.0, 22.0);
      final gap = (size.width - (count * barW)) / (count + 1);
      final paint = Paint()..color = color.withValues(alpha: 0.14);
      for (int i = 0; i < count; i++) {
        final norm = ((effectivePts[i] - eMin) / range).clamp(0.15, 1.0);
        final h = norm * (size.height * 0.48);
        final left = gap + i * (barW + gap);
        final rect = RRect.fromRectAndRadius(Rect.fromLTWH(left, size.height - h, barW, h), const Radius.circular(6));
        canvas.drawRRect(rect, paint);
      }
      return;
    }

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (effectivePts.length - 1);
    final topPad = style == HeroChartStyle.wave ? 0.52 : 0.46;

    for (int i = 0; i < effectivePts.length; i++) {
      final normalizedY = (effectivePts[i] - eMin) / range;
      final y = size.height - (normalizedY * (size.height * topPad)) - 14;
      final x = i * stepX;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY = size.height - (((effectivePts[i - 1] - eMin) / range) * (size.height * topPad)) - 14;
        final midX = prevX + (x - prevX) / 2;
        path.cubicTo(midX, prevY, midX, y, x, y);
        fillPath.cubicTo(midX, prevY, midX, y, x, y);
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

    final linePaint = Paint()
      ..color = color.withValues(alpha: style == HeroChartStyle.wave ? 0.28 : 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = style == HeroChartStyle.wave ? 2.6 : 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    if (style == HeroChartStyle.line) {
      final dotPaint = Paint()..color = color.withValues(alpha: 0.45);
      for (int i = 0; i < effectivePts.length; i++) {
        final normalizedY = (effectivePts[i] - eMin) / range;
        final y = size.height - (normalizedY * (size.height * topPad)) - 14;
        canvas.drawCircle(Offset(i * stepX, y), 2.5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardBgPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.style != style;
}

