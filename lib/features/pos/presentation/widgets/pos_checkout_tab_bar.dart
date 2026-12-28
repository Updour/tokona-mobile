import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PosCheckoutTabBar extends StatelessWidget {
  final int activeTab;
  final int itemCount;
  final ValueChanged<int> onTabChanged;

  const PosCheckoutTabBar({
    super.key,
    required this.activeTab,
    required this.itemCount,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? const Color(0xFF334155) : AppColors.border),
      ),
      child: Row(
        children: [
          _tab(context, 0, 'Keranjang ($itemCount)', Icons.shopping_bag_outlined),
          const SizedBox(width: 4),
          _tab(context, 1, 'Pembayaran', Icons.payments_outlined),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, int index, String label, IconData icon) {
    final selected = activeTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => onTabChanged(index),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? context.surfaceColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? [BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.06), blurRadius: 6, offset: const Offset(0, 2))]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: selected ? AppColors.primary : context.textSub),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? context.textMain : context.textSub,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
