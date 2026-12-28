import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Wraps the root app to provide a Telegram-style circular reveal transition
/// whenever the theme brightness or color preset changes.
class ThemeRevealScope extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ThemeRevealScope({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
  });

  static ThemeRevealScopeState? of(BuildContext context) {
    return context.findAncestorStateOfType<ThemeRevealScopeState>();
  }

  @override
  State<ThemeRevealScope> createState() => ThemeRevealScopeState();
}

class ThemeRevealScopeState extends State<ThemeRevealScope>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;
  late final Animation<double> _animation;

  ui.Image? _snapshot;
  Offset? _origin;
  bool _isTransitioning = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _clearSnapshot();
      }
    });
  }

  @override
  void dispose() {
    _snapshot?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clearSnapshot() {
    final old = _snapshot;
    if (mounted) {
      setState(() {
        _snapshot = null;
        _isTransitioning = false;
      });
    }
    old?.dispose();
  }

  /// Captures the current screen, invokes [onApply] to switch theme, and
  /// reveals the new theme with a smooth circular wave from [origin].
  Future<void> animateChange({
    Offset? origin,
    required VoidCallback onApply,
  }) async {
    if (_isTransitioning) {
      onApply();
      return;
    }

    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || !boundary.attached) {
        onApply();
        return;
      }

      final pixelRatio =
          (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.5).clamp(1.0, 2.0);
      final image = await boundary.toImage(pixelRatio: pixelRatio);

      if (!mounted) {
        image.dispose();
        return;
      }

      setState(() {
        _snapshot?.dispose();
        _snapshot = image;
        _origin = origin;
        _isTransitioning = true;
      });

      // Apply the new theme underneath, then animate the cutout reveal on the next frame.
      onApply();
      _controller.forward(from: 0.0);
    } catch (_) {
      _clearSnapshot();
      onApply();
    }
  }

  /// Helper to compute the global center offset of a tapped widget [context].
  static Offset? centerOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          RepaintBoundary(
            key: _boundaryKey,
            child: widget.child,
          ),
          if (_snapshot != null)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, _) {
                    return ClipPath(
                      clipper: _InvertedCircleRevealClipper(
                        progress: _animation.value,
                        origin: _origin,
                      ),
                      child: RawImage(
                        image: _snapshot,
                        fit: BoxFit.fill,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InvertedCircleRevealClipper extends CustomClipper<Path> {
  final double progress;
  final Offset? origin;

  _InvertedCircleRevealClipper({
    required this.progress,
    this.origin,
  });

  @override
  Path getClip(Size size) {
    // Default origin: top-right corner for a clean diagonal sweep downward.
    final center = origin ?? Offset(size.width * 0.92, size.height * 0.08);
    final maxDx = math.max(center.dx, size.width - center.dx);
    final maxDy = math.max(center.dy, size.height - center.dy);
    final maxRadius = math.sqrt(maxDx * maxDx + maxDy * maxDy);
    final currentRadius = maxRadius * progress;

    final path = Path()..fillType = PathFillType.evenOdd;
    path.addRect(Offset.zero & size);
    path.addOval(Rect.fromCircle(center: center, radius: currentRadius));
    return path;
  }

  @override
  bool shouldReclip(covariant _InvertedCircleRevealClipper oldClipper) {
    return oldClipper.progress != progress || oldClipper.origin != origin;
  }
}
