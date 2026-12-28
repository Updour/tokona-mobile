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
    _NavItemData(
      label: 'Beranda',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      color: Color(0xFF0D9488),
      bgColor: Color(0xFFCCFBF1),
    ),
    _NavItemData(
      label: 'Produk',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      color: Color(0xFF6366F1),
      bgColor: Color(0xFFEEF2FF),
    ),
    _NavItemData(
      label: 'Kasir',
      icon: Icons.point_of_sale_outlined,
      activeIcon: Icons.point_of_sale_rounded,
      color: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
    ),
    _NavItemData(
      label: 'Laporan',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      color: Color(0xFF0284C7),
      bgColor: Color(0xFFE0F2FE),
    ),
    _NavItemData(
      label: 'Akun',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      color: Color(0xFFE11D48),
      bgColor: Color(0xFFFFE4E6),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertNotificationProvider);

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.35 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_items.length, (index) {
          final item = _items[index];
          final isSelected = currentIndex == index;

          bool hasBadge = false;
          if (index == 1 && alerts.hasUrgentStock) {
            hasBadge = true;
          } else if (index == 4 && alerts.hasUrgentKasbon) {
            hasBadge = true;
          }

          return _NavTabButton(
            item: item,
            isSelected: isSelected,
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
  final Color bgColor;

  const _NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.color,
    required this.bgColor,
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
    final activeBg = item.color.withValues(alpha: context.isDark ? 0.22 : 0.13);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 13 : 9, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          boxShadow: isSelected
              ? [BoxShadow(color: item.color.withValues(alpha: 0.16), blurRadius: 10, offset: const Offset(0, 3))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.18 : 1.0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.elasticOut,
                  child: Icon(
                    isSelected ? item.activeIcon : item.icon,
                    color: isSelected ? item.color : context.textSub,
                    size: 20,
                  ),
                ),
                if (hasBadge)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        shape: BoxShape.circle,
                        border: Border.all(color: context.surfaceColor, width: 1.2),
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
                        style: TextStyle(color: item.color, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.2),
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
