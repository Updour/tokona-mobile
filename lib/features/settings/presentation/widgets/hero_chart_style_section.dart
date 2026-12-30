import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class HeroChartStyleSection extends StatelessWidget {
  final AppAppearanceState state;
  final AppAppearanceController notifier;

  const HeroChartStyleSection({super.key, required this.state, required this.notifier});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final subtleBg = isDark ? const Color(0xFF172233) : const Color(0xFFF1F5F9);
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = state.colorPreset.primary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border, width: 0.8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Grafik Latar Kartu Beranda', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                  Text('Tampilkan line/bar/wave chart di kartu atas', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                ]),
              ),
              Switch.adaptive(
                value: state.heroChartEnabled,
                activeTrackColor: accent,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  notifier.setHeroChartEnabled(v);
                },
              ),
            ],
          ),
          if (state.heroChartEnabled) ...[
            const SizedBox(height: 8),
            Row(
              children: HeroChartStyle.values.map((st) {
                final selected = state.heroChartStyle == st;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: st != HeroChartStyle.wave ? 6 : 0),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.setHeroChartStyle(st);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? accent : context.surfaceColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: selected ? accent : border, width: 0.8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(st.icon, size: 14, color: selected ? Colors.white : context.textSub),
                            const SizedBox(width: 4),
                            Text(st.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: selected ? Colors.white : context.textMain)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
