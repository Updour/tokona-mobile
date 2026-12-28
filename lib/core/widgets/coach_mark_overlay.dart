import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/coach_mark_painter.dart';

class CoachMarkStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;

  const CoachMarkStep({required this.targetKey, required this.title, required this.description, required this.icon});
}

class CoachMarkOverlay {
  static Future<void> show(
    BuildContext context, {
    required String tourId,
    required List<CoachMarkStep> steps,
    bool force = false,
  }) async {
    if (steps.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'coach_mark_done_$tourId';
    if (!force && (prefs.getBool(key) ?? false)) return;
    if (!context.mounted) return;

    final validSteps = steps.where((s) => _getRect(s.targetKey) != null).toList();
    if (validSteps.isEmpty) return;

    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CoachMarkModal(
        steps: validSteps,
        onFinish: () async {
          await prefs.setBool(key, true);
          entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }

  static Rect? _getRect(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    final pos = box.localToGlobal(Offset.zero);
    return (pos & box.size).inflate(6);
  }
}

class _CoachMarkModal extends StatefulWidget {
  final List<CoachMarkStep> steps;
  final VoidCallback onFinish;

  const _CoachMarkModal({required this.steps, required this.onFinish});

  @override
  State<_CoachMarkModal> createState() => _CoachMarkModalState();
}

class _CoachMarkModalState extends State<_CoachMarkModal> with TickerProviderStateMixin {
  int _index = 0;
  late Rect _fromRect;
  late Rect _toRect;
  late final AnimationController _moveCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _lineCtrl;

  @override
  void initState() {
    super.initState();
    _toRect = CoachMarkOverlay._getRect(widget.steps[0].targetKey) ?? const Rect.fromLTWH(100, 200, 160, 48);
    _fromRect = _toRect;
    _moveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))..value = 1.0;
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
    _lineCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();
  }

  @override
  void dispose() {
    _moveCtrl.dispose();
    _pulseCtrl.dispose();
    _lineCtrl.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_index + 1 >= widget.steps.length) {
      widget.onFinish();
      return;
    }
    final nextRect = CoachMarkOverlay._getRect(widget.steps[_index + 1].targetKey);
    setState(() {
      _fromRect = Rect.lerp(_fromRect, _toRect, Curves.easeOutCubic.transform(_moveCtrl.value)) ?? _toRect;
      _index++;
      if (nextRect != null) _toRect = nextRect;
    });
    _moveCtrl.forward(from: 0);
    _lineCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final step = widget.steps[_index];
    final isLast = _index + 1 == widget.steps.length;

    return Material(
      type: MaterialType.transparency,
      textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.textMain,
            decoration: TextDecoration.none,
          ),
      child: AnimatedBuilder(
        animation: Listenable.merge([_moveCtrl, _pulseCtrl, _lineCtrl]),
        builder: (context, _) {
          final currentRect = Rect.lerp(_fromRect, _toRect, Curves.easeOutCubic.transform(_moveCtrl.value)) ?? _toRect;
          final showBelow = currentRect.center.dy < size.height * 0.52;
          final tooltipTop = showBelow ? currentRect.bottom + 26 : (currentRect.top - 178).clamp(24.0, size.height - 200);
          final anchorY = showBelow ? tooltipTop : tooltipTop + 148;

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: _next,
                  child: CustomPaint(
                    painter: CoachMarkPainter(
                      spotlightRect: currentRect,
                      tooltipAnchor: Offset(currentRect.center.dx, anchorY),
                      pulseValue: _pulseCtrl.value,
                      lineProgress: Curves.easeOutCubic.transform(_lineCtrl.value),
                      accentColor: AppColors.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                top: tooltipTop,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(anim), child: child),
                  ),
                  child: _buildCard(step, isLast),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCard(CoachMarkStep step, bool isLast) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: ValueKey(_index),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
                child: Icon(step.icon, size: 16, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(step.title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain, decoration: TextDecoration.none))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                child: Text('${_index + 1}/${widget.steps.length}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(step.description, style: TextStyle(fontSize: 12, height: 1.4, color: context.textSub)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: widget.onFinish, child: Text('Lewati', style: TextStyle(fontSize: 12, color: context.textSub))),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: _next,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(isLast ? 'Selesai' : 'Lanjut', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
