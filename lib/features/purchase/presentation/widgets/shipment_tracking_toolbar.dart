import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';

class ShipmentTrackingToolbar extends StatelessWidget {
  final String waybillNo;
  final List<CourierConfigModel> couriers;
  final CourierConfigModel selectedConfig;
  final bool isSyncingCouriers;
  final VoidCallback onSyncCouriers;
  final VoidCallback onRefresh;
  final VoidCallback onClose;
  final ValueChanged<CourierConfigModel> onSelectCourier;

  const ShipmentTrackingToolbar({
    super.key,
    required this.waybillNo,
    required this.couriers,
    required this.selectedConfig,
    required this.isSyncingCouriers,
    required this.onSyncCouriers,
    required this.onRefresh,
    required this.onClose,
    required this.onSelectCourier,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      selectedConfig.name,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0284C7)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Resi: $waybillNo',
                      style: AppTypography.headingSmall.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: isSyncingCouriers
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : const Icon(Icons.cloud_download_outlined, color: AppColors.primary, size: 20),
              tooltip: 'Sinkronkan Daftar Kurir',
              onPressed: isSyncingCouriers ? null : onSyncCouriers,
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 22),
              tooltip: 'Perbarui Status',
              onPressed: onRefresh,
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
              onPressed: onClose,
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: couriers.map((cfg) {
              final selected = selectedConfig.id == cfg.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    cfg.name,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : (isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary),
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                  onSelected: (val) {
                    if (val) onSelectCourier(cfg);
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
