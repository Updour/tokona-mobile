import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PurchaseChannelSelector extends StatelessWidget {
  final String purchaseType;
  final String platform;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onPlatformChanged;

  const PurchaseChannelSelector({
    super.key,
    required this.purchaseType,
    required this.platform,
    required this.onTypeChanged,
    required this.onPlatformChanged,
  });

  static const List<String> defaultPlatforms = ['Shopee', 'TikTok', 'Tokopedia', 'Lazada', 'Lainnya'];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _channelPill(context, icon: Icons.storefront_outlined, label: 'Offline', sub: 'Supplier', color: AppColors.primary, selected: purchaseType == 'offline', onTap: () => onTypeChanged('offline'))),
            const SizedBox(width: 7),
            Expanded(child: _channelPill(context, icon: Icons.shopping_bag_outlined, label: 'Online', sub: 'Marketplace', color: const Color(0xFFEA580C), selected: purchaseType == 'online', onTap: () => onTypeChanged('online'))),
            const SizedBox(width: 7),
            Expanded(child: _channelPill(context, icon: Icons.handshake_outlined, label: 'Co-Order', sub: 'Mitra', color: const Color(0xFFD97706), selected: purchaseType == 'co_order', onTap: () => onTypeChanged('co_order'))),
          ],
        ),
        if (purchaseType == 'online') ...[
          const SizedBox(height: 9),
          SizedBox(
            height: 31,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: defaultPlatforms.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final p = defaultPlatforms[idx];
                final active = platform == p;
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onPlatformChanged(p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFEA580C) : context.subtleBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: active ? const Color(0xFFEA580C) : border),
                    ),
                    child: Text(p, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? Colors.white : context.textSub)),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _channelPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String sub,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final fg = isDark ? Color.lerp(color, Colors.white, 0.24)! : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: isDark ? 0.22 : 0.11) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? fg : border, width: selected ? 1.4 : 0.9),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14.5, color: selected ? fg : context.textSub),
                const SizedBox(width: 4),
                Flexible(child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? fg : context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: selected ? fg.withValues(alpha: 0.9) : context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
