import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_menu_builder.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_menu_data.dart';

class ProfileMenuSection extends ConsumerWidget {
  const ProfileMenuSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertNotificationProvider);
    final groups = buildProfileMenuGroups(context, alerts);

    return Column(
      children: groups.map((g) => _buildGroup(context, g)).toList(),
    );
  }

  Widget _buildGroup(BuildContext context, ProfileMenuGroup group) {
    final isDark = context.isDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: group.initiallyExpanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            iconColor: context.textSub,
            collapsedIconColor: context.textSub,
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: group.iconColor.withValues(alpha: isDark ? 0.20 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(group.icon, color: group.iconColor, size: 20),
            ),
            title: Text(
              group.title,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: context.textMain),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            children: [
              Divider(height: 1, indent: 16, endIndent: 16, color: context.subtleBg),
              ...group.items.asMap().entries.map((entry) {
                return _buildTile(context, entry.value, entry.key == group.items.length - 1);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, ProfileMenuItem item, bool isLast) {
    final isDark = context.isDark;
    return Column(
      children: [
        ListTile(
          onTap: item.onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.color, size: 18),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: context.textMain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.badgeText != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: item.badgeColor ?? AppColors.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.badgeText!,
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            item.subtitle,
            style: TextStyle(fontSize: 11.5, color: context.textSub),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(Icons.chevron_right_rounded, size: 20, color: context.textSub),
        ),
        if (!isLast) Divider(height: 1, indent: 68, endIndent: 16, color: context.subtleBg),
      ],
    );
  }
}
