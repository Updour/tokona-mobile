import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/dashboard/domain/models/shortcut_menu_item.dart';
import 'package:tokona/features/dashboard/presentation/controllers/shortcut_controller.dart';
import 'package:tokona/features/dashboard/presentation/utils/shortcut_action_dispatcher.dart';
import 'package:tokona/features/settings/presentation/controllers/rbac_controller.dart';

class AllMenusCategorySection extends ConsumerWidget {
  final String category;
  final List<ShortcutMenuItem> items;
  final List<String> pinnedIds;
  final bool isEditMode;
  final AlertNotificationState alerts;
  final int activeOrdersCount;
  final int heldOrdersCount;
  final ValueChanged<int>? onNavigateTab;

  const AllMenusCategorySection({
    super.key,
    required this.category,
    required this.items,
    required this.pinnedIds,
    required this.isEditMode,
    required this.alerts,
    required this.activeOrdersCount,
    required this.heldOrdersCount,
    this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 8 : 0),
          child: Row(
            children: [
              Expanded(child: _buildBentoCard(context, ref, items[i])),
              const SizedBox(width: 8),
              if (i + 1 < items.length)
                Expanded(child: _buildBentoCard(context, ref, items[i + 1]))
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 7, left: 2),
          child: Text(
            category.toUpperCase(),
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.7),
          ),
        ),
        ...rows,
      ],
    );
  }

  Widget _buildBentoCard(BuildContext context, WidgetRef ref, ShortcutMenuItem item) {
    final isDark = context.isDark;
    final isPinned = pinnedIds.contains(item.id);
    final user = ref.watch(authProvider).currentUser;
    final isAllowed = ref.watch(rbacProvider.notifier).canAccessShortcut(user, item.id);

    int badge = 0;
    bool isErrorBadge = false;
    if (item.id == 'jadwal_wa') badge = heldOrdersCount;
    if (item.id == 'pesanan_masuk') badge = activeOrdersCount;
    if (item.id == 'jatuh_tempo') {
      badge = alerts.totalUrgentKasbon;
      isErrorBadge = alerts.hasOverdueKasbon;
    }
    if (item.id == 'katalog') {
      badge = alerts.totalUrgentStock;
      isErrorBadge = alerts.outOfStockCount > 0;
    }

    final cardColor = isDark ? const Color(0xFF131C2E) : context.surfaceColor;
    final borderColor = (isEditMode && isPinned)
        ? AppColors.primary
        : (isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0));

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor, width: (isEditMode && isPinned) ? 1.5 : 0.85),
        boxShadow: [
          BoxShadow(
            color: item.iconColor.withValues(alpha: isDark ? 0.12 : 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (isEditMode) {
              HapticFeedback.selectionClick();
              ref.read(shortcutControllerProvider.notifier).togglePin(item.id);
            } else {
              Navigator.pop(context);
              ShortcutActionDispatcher.dispatch(context, ref, item.id, onNavigateTab: onNavigateTab);
            }
          },
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isAllowed ? item.iconColor.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, size: 18, color: isAllowed ? item.iconColor : context.textSub),
                    ),
                    if (isEditMode)
                      Icon(
                        isPinned ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color: isPinned ? AppColors.primary : context.textSub,
                      )
                    else if (badge > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isErrorBadge ? AppColors.error : item.iconColor,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.label,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: isAllowed ? context.textMain : context.textSub),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: TextStyle(fontSize: 10.5, color: context.textSub, height: 1.25),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
