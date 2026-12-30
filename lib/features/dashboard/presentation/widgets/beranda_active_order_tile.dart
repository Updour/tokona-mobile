import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_sheet.dart';

class BerandaActiveOrderTile extends StatelessWidget {
  final PurchaseModel order;
  final VoidCallback onConfirmArrival;

  const BerandaActiveOrderTile({
    super.key,
    required this.order,
    required this.onConfirmArrival,
  });

  ({String label, Color color, IconData icon})? _estimateBadge(DateTime? start, DateTime? end) {
    final target = end ?? start;
    if (target == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(target.year, target.month, target.day);
    final diff = dueDay.difference(today).inDays;
    final df = DateFormat('dd MMM');
    if (diff < 0) return (label: 'Telat ${-diff} hr', color: const Color(0xFFDC2626), icon: Icons.warning_amber_rounded);
    if (diff == 0) return (label: 'Est. Hari ini', color: const Color(0xFFD97706), icon: Icons.schedule_rounded);
    if (diff == 1) return (label: 'Est. Besok', color: const Color(0xFFD97706), icon: Icons.schedule_rounded);
    final range = (start != null && end != null && start.day != end.day)
        ? '${DateFormat('dd').format(start)}–${df.format(end)}'
        : df.format(target);
    return (label: 'Est. $range', color: const Color(0xFF0284C7), icon: Icons.event_available_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final p = order;
    final isDark = context.isDark;
    final isPo = p.isPreOrder;
    final statusColor = isPo ? const Color(0xFFD97706) : AppColors.primary;
    final statusFg = isDark ? Color.lerp(statusColor, Colors.white, 0.25)! : statusColor;
    final statusLabel = isPo ? 'PO ${p.poDays ?? 3} hr' : 'OTW';
    final est = _estimateBadge(p.estimatedArrival, p.estimatedArrivalEnd);
    final rawTrack = p.trackingNumber?.trim() ?? '';
    final trackMatch = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(rawTrack);
    final courier = trackMatch?.group(1)?.trim() ?? 'Kurir';
    final waybill = trackMatch?.group(2)?.trim() ?? rawTrack;
    final senderName = (p.supplierName?.trim().isNotEmpty == true) ? p.supplierName!.trim() : p.invoiceNumber;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: waybill.isNotEmpty
              ? () => ShipmentTrackingSheet.show(context, waybillNo: waybill, courier: courier, supplierName: senderName, onConfirmArrival: onConfirmArrival)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(senderName, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 6),
                    Text(CurrencyFormatter.format(p.grandTotal), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    _chip(statusLabel, statusColor, statusFg, isDark),
                    if (est != null)
                      _chip(est.label, est.color, isDark ? Color.lerp(est.color, Colors.white, 0.25)! : est.color, isDark, icon: est.icon),
                    if (p.platform?.trim().isNotEmpty == true)
                      _chip(p.platform!.trim(), const Color(0xFF7C3AED), isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9), isDark),
                    if (waybill.isNotEmpty)
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: waybill));
                          AppToast.showSuccess(context, 'No. resi disalin');
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: _chip('$courier • $waybill', const Color(0xFF16A34A), isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D), isDark, mono: true),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.items.isNotEmpty ? p.items.map((i) => '${i.quantity.toStringAsFixed(0)} ${i.unitName}').join(', ') : p.invoiceNumber,
                        style: TextStyle(fontSize: 11, color: context.textSub),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: onConfirmArrival,
                      icon: const Icon(Icons.check_rounded, size: 13),
                      label: const Text('Terima', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        minimumSize: const Size(0, 28),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color base, Color fg, bool isDark, {IconData? icon, bool mono = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: BoxDecoration(
          color: base.withValues(alpha: isDark ? 0.22 : 0.11),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 10.5, color: fg), const SizedBox(width: 3)],
            Flexible(
              child: Text(
                label,
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: fg, fontFamily: mono ? 'monospace' : null),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}
