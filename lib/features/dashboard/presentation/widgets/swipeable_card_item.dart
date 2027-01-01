import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/features/dashboard/presentation/widgets/swipeable_card_bg_painter.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class SwipeableCardItem extends ConsumerStatefulWidget {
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
  ConsumerState<SwipeableCardItem> createState() => _SwipeableCardItemState();
}

class _SwipeableCardItemState extends ConsumerState<SwipeableCardItem>
    with SingleTickerProviderStateMixin {
  static final _rpRegex = RegExp(r'^-?Rp[\d\.]+$');
  static final _rpFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  late final AnimationController _loopCtrl;
  double _prevAmount = 0;

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
    _prevAmount = _parseRp(widget.mainValue) ?? 0;
  }

  @override
  void didUpdateWidget(covariant SwipeableCardItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mainValue != widget.mainValue) {
      _prevAmount = _parseRp(oldWidget.mainValue) ?? 0;
    }
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    super.dispose();
  }

  double? _parseRp(String raw) {
    final trimmed = raw.trim();
    if (!_rpRegex.hasMatch(trimmed)) return null;
    final neg = trimmed.startsWith('-');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    final val = double.tryParse(digits);
    if (val == null) return null;
    return neg ? -val : val;
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appAppearanceProvider);
    final parsedTarget = _parseRp(widget.mainValue);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: widget.gradient.first.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (appearance.heroChartEnabled)
            Positioned.fill(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('${widget.title}_${widget.sparklineData.hashCode}'),
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, drawProgress, _) {
                    return AnimatedBuilder(
                      animation: _loopCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: SwipeableCardBgPainter(
                            data: widget.sparklineData,
                            color: Colors.white,
                            style: appearance.heroChartStyle,
                            pulse: _loopCtrl.value,
                            drawProgress: drawProgress,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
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
                          onTap: widget.onBadgeTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: widget.badgeBg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.7),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.hasLiveDot) ...[
                                  AnimatedBuilder(
                                    animation: _loopCtrl,
                                    builder: (_, _) {
                                      final glow = 0.55 + 0.45 * math.sin(_loopCtrl.value * 2 * math.pi * 2);
                                      return Container(
                                        width: 6.5,
                                        height: 6.5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFF34D399),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF34D399).withValues(alpha: glow),
                                              blurRadius: 6,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Text(
                                  widget.badgeText,
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.4),
                                ),
                                if (widget.onBadgeTap != null) ...[
                                  const SizedBox(width: 2),
                                  const Icon(Icons.arrow_drop_down_rounded, size: 14, color: Colors.white),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(widget.icon, color: Colors.white.withValues(alpha: 0.92), size: 18),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: TextStyle(color: Colors.white.withValues(alpha: 0.84), fontSize: 11, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: parsedTarget != null
                              ? TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: _prevAmount, end: parsedTarget),
                                  duration: const Duration(milliseconds: 550),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, val, _) => Text(
                                    _rpFormatter.format(val.round()),
                                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                                    maxLines: 1,
                                  ),
                                )
                              : AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  child: Text(
                                    widget.mainValue,
                                    key: ValueKey<String>(widget.mainValue),
                                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                                    maxLines: 1,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.7),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Text('${widget.footerLeftLabel}: ', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10)),
                                Flexible(
                                  child: Text(
                                    widget.footerLeftValue,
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
                                if (widget.footerRightLabel.isNotEmpty)
                                  Text('${widget.footerRightLabel}: ', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 10)),
                                Flexible(
                                  child: Text(
                                    widget.footerRightValue,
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
