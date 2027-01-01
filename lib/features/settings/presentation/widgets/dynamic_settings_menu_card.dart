import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/product/presentation/widgets/stock_batch_log_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/audit_log_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/dynamic_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/hpp_method_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/rbac_management_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/sync_hpp_sheet.dart';
import 'package:tokona/features/sync/presentation/widgets/sync_detail_bottom_sheet.dart';

class DynamicSettingsMenuCard extends StatelessWidget {
  const DynamicSettingsMenuCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0), width: 0.9),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0284C7).withValues(alpha: isDark ? 0.10 : 0.06), blurRadius: 16, offset: const Offset(0, 5)),
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.04), blurRadius: 12, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7.5),
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.tune_rounded, color: context.textMain, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preferensi Toko',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain),
                    ),
                    Text(
                      'Notif, kurir & template WA',
                      style: TextStyle(fontSize: 11, color: context.textSub),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => DynamicSettingsSheet.show(context, initialTab: 0),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Buka',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textMain),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 15, color: context.textSub),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildChip(context, 'Log Audit', Icons.history_toggle_off_rounded, const Color(0xFFD97706), () => AuditLogSheet.show(context)),
                const SizedBox(width: 5),
                _buildChip(context, 'Izin RBAC', Icons.admin_panel_settings_rounded, const Color(0xFF0F766E), () => RbacManagementSheet.show(context)),
                const SizedBox(width: 5),
                _buildChip(context, 'Notif', Icons.notifications_active_rounded, const Color(0xFF0284C7), () => DynamicSettingsSheet.show(context, initialTab: 0)),
                const SizedBox(width: 5),
                _buildChip(context, 'J&T', Icons.local_shipping_rounded, const Color(0xFF0D9488), () => DynamicSettingsSheet.show(context, initialTab: 1)),
                const SizedBox(width: 5),
                _buildChip(context, 'Pesan WA', Icons.chat_rounded, const Color(0xFF4F46E5), () => DynamicSettingsSheet.show(context, initialTab: 2)),
                const SizedBox(width: 5),
                _buildChip(context, 'Sync Cloud', Icons.cloud_sync_rounded, const Color(0xFF16A34A), () => SyncDetailBottomSheet.show(context)),
                const SizedBox(width: 5),
                _buildChip(context, 'Metode HPP', Icons.calculate_outlined, const Color(0xFF7C3AED), () => HppMethodSettingsSheet.show(context)),
                const SizedBox(width: 5),
                _buildChip(context, 'Sync HPP', Icons.sync_rounded, const Color(0xFFEA580C), () => SyncHppSheet.show(context)),
                const SizedBox(width: 5),
                _buildChip(context, 'Log Batch', Icons.layers_outlined, const Color(0xFF0284C7), () => StockBatchLogSheet.show(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: color.withValues(alpha: context.isDark ? 0.16 : 0.08),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textMain),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
