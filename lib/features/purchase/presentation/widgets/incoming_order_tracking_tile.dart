import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_sheet.dart';

class IncomingOrderTrackingTile extends StatelessWidget {
  final String courierName;
  final String waybillCode;
  final VoidCallback onConfirmArrival;
  final VoidCallback? onEditTracking;

  const IncomingOrderTrackingTile({
    super.key,
    required this.courierName,
    required this.waybillCode,
    required this.onConfirmArrival,
    this.onEditTracking,
  });

  void _openTracking(BuildContext context) {
    ShipmentTrackingSheet.show(
      context,
      waybillNo: waybillCode,
      courier: courierName,
      onConfirmArrival: onConfirmArrival,
    );
  }

  void _copyResi(BuildContext context) {
    Clipboard.setData(ClipboardData(text: waybillCode));
    AppToast.showSuccess(context, 'No. resi disalin');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F2A22) : const Color(0xFFF0FDF4);
    final border = isDark ? const Color(0xFF1E5A46) : const Color(0xFFBBF7D0);
    final textColor = isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
    final iconColor = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

    return Container(
      padding: const EdgeInsets.fromLTRB(7, 2, 2, 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            decoration: BoxDecoration(color: const Color(0xFF0284C7), borderRadius: BorderRadius.circular(4)),
            child: Text(courierName, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: () => _copyResi(context),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        waybillCode,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textColor, fontFamily: 'monospace'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.copy_rounded, size: 12, color: iconColor.withValues(alpha: 0.85)),
                  ],
                ),
              ),
            ),
          ),
          if (onEditTracking != null)
            SizedBox(
              width: 28,
              height: 28,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 16,
                icon: Icon(Icons.more_vert_rounded, size: 16, color: iconColor),
                tooltip: 'Opsi Resi',
                onSelected: (v) {
                  if (v == 'copy') _copyResi(context);
                  if (v == 'edit') onEditTracking?.call();
                  if (v == 'track') _openTracking(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'track', child: Text('Lacak Paket')),
                  PopupMenuItem(value: 'copy', child: Text('Salin No. Resi')),
                  PopupMenuItem(value: 'edit', child: Text('Ubah No. Resi')),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.chevron_right_rounded, size: 16, color: iconColor),
            ),
        ],
      ),
    );
  }
}
