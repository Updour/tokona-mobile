import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class AiCopilotThinkingBubble extends StatefulWidget {
  const AiCopilotThinkingBubble({super.key});

  @override
  State<AiCopilotThinkingBubble> createState() => _AiCopilotThinkingBubbleState();
}

class _AiCopilotThinkingBubbleState extends State<AiCopilotThinkingBubble> with SingleTickerProviderStateMixin {
  static const _phases = [
    'Menganalisa pertanyaan...',
    'Membaca data toko...',
    'Menyusun jawaban...',
  ];

  late final AnimationController _ctrl;
  Timer? _phaseTimer;
  int _phaseIdx = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
    _phaseTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (mounted) setState(() => _phaseIdx = (_phaseIdx + 1) % _phases.length);
    });
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final bg = isDark ? const Color(0xFF172233) : const Color(0xFFF1F5F9);
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10, right: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(5),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final scale = 0.88 + 0.18 * (0.5 - (_ctrl.value - 0.5).abs()) * 2;
                return Transform.scale(
                  scale: scale,
                  child: Icon(Icons.auto_awesome_rounded, size: 15, color: accent),
                );
              },
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: Text(
                _phases[_phaseIdx],
                key: ValueKey(_phaseIdx),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textSub),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final t = (_ctrl.value - i * 0.18) % 1.0;
                  final dy = t < 0.4 ? -3.5 * (1 - (t / 0.4 - 0.5).abs() * 2) : 0.0;
                  final alpha = t < 0.4 ? 1.0 : 0.35;
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(color: accent.withValues(alpha: alpha), shape: BoxShape.circle),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
