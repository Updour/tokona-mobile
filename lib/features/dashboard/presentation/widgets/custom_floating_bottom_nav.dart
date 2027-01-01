import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';

class CustomFloatingBottomNav extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomFloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_NavItemData> _items = [
    _NavItemData(label: 'Beranda', icon: Icons.home_outlined, activeIcon: Icons.home_rounded, color: Color(0xFF0D9488)),
    _NavItemData(label: 'Produk', icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2_rounded, color: Color(0xFF6366F1)),
    _NavItemData(label: 'Kasir', icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale_rounded, color: Color(0xFFF59E0B)),
    _NavItemData(label: 'Laporan', icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart_rounded, color: Color(0xFF0EA5E9)),
    _NavItemData(label: 'Akun', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, color: Color(0xFFF43F5E)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertNotificationProvider);
    final isDark = context.isDark;
    final activeColor = _items[currentIndex.clamp(0, _items.length - 1)].color;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: isDark ? 0.94 : 0.98),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: activeColor.withValues(alpha: isDark ? 0.28 : 0.18),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: activeColor.withValues(alpha: isDark ? 0.16 : 0.12),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_items.length, (index) {
          final item = _items[index];
          final hasBadge = (index == 1 && alerts.hasUrgentStock) || (index == 4 && alerts.hasUrgentKasbon);
          return _NavTabButton(
            item: item,
            isSelected: currentIndex == index,
            hasBadge: hasBadge,
            onTap: () {
              HapticFeedback.lightImpact();
              onTap(index);
            },
          );
        }),
      ),
    );
  }
}

class _NavItemData {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Color color;

  const _NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.color,
  });
}

class _NavTabButton extends StatelessWidget {
  final _NavItemData item;
  final bool isSelected;
  final bool hasBadge;
  final VoidCallback onTap;

  const _NavTabButton({
    required this.item,
    required this.isSelected,
    required this.hasBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final activeFg = isDark ? Color.lerp(item.color, Colors.white, 0.28)! : item.color;
    final inactiveFg = Color.lerp(context.textSub, item.color, isDark ? 0.22 : 0.18)!;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 13 : 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    item.color.withValues(alpha: isDark ? 0.28 : 0.16),
                    item.color.withValues(alpha: isDark ? 0.14 : 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: activeFg.withValues(alpha: isDark ? 0.35 : 0.25), width: 0.8)
              : null,
          boxShadow: isSelected
              ? [BoxShadow(color: item.color.withValues(alpha: isDark ? 0.20 : 0.12), blurRadius: 10, offset: const Offset(0, 2))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                TweenAnimationBuilder<double>(
                  key: ValueKey('${item.label}_$isSelected'),
                  tween: Tween<double>(begin: isSelected ? 0.82 : 1.0, end: isSelected ? 1.1 : 1.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                  child: Icon(
                    isSelected ? item.activeIcon : item.icon,
                    color: isSelected ? activeFg : inactiveFg,
                    size: 20,
                  ),
                ),
                if (hasBadge)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 7.5,
                      height: 7.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                        border: Border.all(color: context.surfaceColor, width: 1.2),
                        boxShadow: [BoxShadow(color: const Color(0xFFEF4444).withValues(alpha: 0.55), blurRadius: 4)],
                      ),
                    ),
                  ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: isSelected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        item.label,
                        style: TextStyle(color: activeFg, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: -0.1),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
