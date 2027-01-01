import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/data/services/courier_config_service.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_sheet.dart';

class PurchaseTrackingSection extends StatelessWidget {
  final String rawTracking;
  final VoidCallback? onConfirmArrival;

  const PurchaseTrackingSection({
    super.key,
    required this.rawTracking,
    this.onConfirmArrival,
  });

  @override
  Widget build(BuildContext context) {
    final raw = rawTracking.trim();
    String courier = 'J&T Cargo';
    String waybill = raw;
    final bracket = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(raw);
    if (bracket != null) {
      courier = bracket.group(1)?.trim() ?? 'J&T Cargo';
      waybill = bracket.group(2)?.trim() ?? raw;
    } else {
      courier = CourierConfigService.resolveCourier(
        waybillNo: waybill,
        configs: CourierConfigModel.defaultConfigs,
      ).name;
    }

    final isDark = context.isDark;
    final infoAccent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0B1F33) : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: infoAccent.withValues(alpha: isDark ? 0.30 : 0.35)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ekspedisi', style: AppTypography.bodySmall.copyWith(color: context.textSub)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(color: infoAccent.withValues(alpha: isDark ? 0.22 : 1.0), borderRadius: BorderRadius.circular(6)),
                child: Text(courier, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF7DD3FC) : Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('No. Resi', style: AppTypography.bodySmall.copyWith(color: context.textSub)),
              Row(
                children: [
                  Text(waybill, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: waybill));
                      AppToast.showSuccess(context, 'No. resi disalin');
                    },
                    child: Icon(Icons.copy_rounded, size: 14, color: infoAccent),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => ShipmentTrackingSheet.show(
                context,
                waybillNo: waybill,
                courier: courier,
                onConfirmArrival: onConfirmArrival,
              ),
              borderRadius: BorderRadius.circular(12),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.local_shipping_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 6),
                    Text('Lacak Paket', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

