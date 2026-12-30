import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_menu_builder.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_menu_data.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class ProfileMenuSection extends ConsumerWidget {
  const ProfileMenuSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertNotificationProvider);
    final batchScanEnabled = ref.watch(appPreferencesProvider.select((p) => p.enableBatchReceiptScan));
    final accountingEnabled = ref.watch(accountingSettingsProvider.select((a) => a.enabled));
    final aiCfg = ref.watch(aiAssistantSettingsProvider);
    final groups = buildProfileMenuGroups(
      context,
      alerts,
      batchScanEnabled: batchScanEnabled,
      accountingEnabled: accountingEnabled,
      aiRestockEnabled: aiCfg.masterEnabled && aiCfg.autoRestockDraft,
    );

    return Column(
      children: groups.map((g) => _buildGroup(context, g)).toList(),
    );
  }

  Widget _buildGroup(BuildContext context, ProfileMenuGroup group) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final groupFg = isDark ? Color.lerp(group.iconColor, Colors.white, 0.22)! : group.iconColor;
    final hasUrgent = group.items.any((i) => i.badgeText != null);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: group.initiallyExpanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
            childrenPadding: const EdgeInsets.only(bottom: 6),
            iconColor: context.textMain,
            collapsedIconColor: context.textSub,
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: group.iconColor.withValues(alpha: isDark ? 0.20 : 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(group.icon, color: groupFg, size: 19),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    group.title,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasUrgent)
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${group.items.length}',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              group.items.map((e) => e.title).take(3).join(' • '),
              style: TextStyle(fontSize: 10.5, color: context.textSub),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            children: [
              Divider(height: 1, indent: 14, endIndent: 14, color: border),
              ...group.items.asMap().entries.map((entry) {
                return _buildTile(context, entry.value, entry.key == group.items.length - 1, border);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, ProfileMenuItem item, bool isLast, Color border) {
    final isDark = context.isDark;
    final fg = isDark ? Color.lerp(item.color, Colors.white, 0.24)! : item.color;
    return Column(
      children: [
        ListTile(
          dense: true,
          onTap: item.onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: fg, size: 17),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: context.textMain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.badgeText != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: item.badgeColor ?? AppColors.error,
                    borderRadius: BorderRadius.circular(8),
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
            style: TextStyle(fontSize: 11, color: context.textSub),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(Icons.chevron_right_rounded, size: 18, color: context.textSub),
        ),
        if (!isLast) Divider(height: 1, indent: 62, endIndent: 14, color: border),
      ],
    );
  }
}
