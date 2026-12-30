import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_order_tracking_tile.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_sheet.dart';

class IncomingOrderCard extends StatelessWidget {
  final PurchaseModel purchase;
  final VoidCallback onConfirmArrival;
  final VoidCallback onCancel;
  final VoidCallback? onMarkShipped;
  final VoidCallback? onEditTracking;

  const IncomingOrderCard({
    super.key,
    required this.purchase,
    required this.onConfirmArrival,
    required this.onCancel,
    this.onMarkShipped,
    this.onEditTracking,
  });

  String get _courierName {
    final raw = purchase.trackingNumber?.trim() ?? '';
    return RegExp(r'^\[([^\]]+)\]').firstMatch(raw)?.group(1)?.trim() ?? 'J&T Cargo';
  }

  String get _waybillCode {
    final raw = purchase.trackingNumber?.trim() ?? '';
    return RegExp(r'^\[[^\]]+\]\s*(.*)$').firstMatch(raw)?.group(1)?.trim() ?? raw;
  }

  @override
  Widget build(BuildContext context) {
    final p = purchase;
    final isDark = context.isDark;
    final isPo = p.isPreOrder;
    final accent = isPo
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706))
        : (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E));
    final green = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final df = DateFormat('dd MMM');
    final estLabel = p.estimatedArrival != null
        ? (p.estimatedArrivalEnd != null ? '${df.format(p.estimatedArrival!)}–${df.format(p.estimatedArrivalEnd!)}' : df.format(p.estimatedArrival!))
        : null;
    final senderName = (p.supplierName != null && p.supplierName!.trim().isNotEmpty)
        ? p.supplierName!.trim()
        : (p.platform ?? 'Supplier Toko');

    final hasTracking = p.trackingNumber != null && p.trackingNumber!.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: hasTracking
            ? () => ShipmentTrackingSheet.show(
                  context,
                  waybillNo: _waybillCode,
                  courier: _courierName,
                  supplierName: senderName,
                  onConfirmArrival: onConfirmArrival,
                )
            : onEditTracking,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? context.subtleBg : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.035), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                senderName,
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                p.platform != null && p.platform!.isNotEmpty && p.supplierName != null
                                    ? '${p.invoiceNumber} • ${p.platform}'
                                    : p.invoiceNumber,
                                style: TextStyle(fontSize: 10.5, color: context.textSub),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CurrencyFormatter.format(p.grandTotal),
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        _pill(isPo ? 'PO ${p.poDays ?? 3}H' : 'Pengiriman', accent, isDark),
                        if (estLabel != null) _pill('Est $estLabel', green, isDark),
                        if (p.isCoOrder) _pill('Co-Order: ${p.coPartner ?? "Mitra"}', const Color(0xFFF59E0B), isDark),
                        if (p.isCoOrder && p.coProfit > 0) _pill('+${CurrencyFormatter.format(p.coProfit)}', green, isDark),
                        if (p.deviceTag != null && p.deviceTag!.isNotEmpty) _pill(p.deviceTag!, context.textSub, isDark),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      p.items.isNotEmpty
                          ? p.items.map((i) => '${i.quantity.toStringAsFixed(0)} ${i.unitName} ${i.productName ?? ""}').join(', ')
                          : 'Pesanan ${p.invoiceNumber}',
                      style: TextStyle(fontSize: 11.5, color: context.textSub),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    if (p.trackingNumber != null && p.trackingNumber!.trim().isNotEmpty)
                      IncomingOrderTrackingTile(
                        courierName: _courierName,
                        waybillCode: _waybillCode,
                        onConfirmArrival: onConfirmArrival,
                        onEditTracking: onEditTracking,
                      )
                    else if (onEditTracking != null)
                      InkWell(
                        onTap: onEditTracking,
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: accent.withValues(alpha: 0.30)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_rounded, size: 14, color: accent),
                              const SizedBox(width: 4),
                              Text('Tambah No. Resi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        InkWell(
                          onTap: onCancel,
                          borderRadius: BorderRadius.circular(9),
                          child: Tooltip(
                            message: 'Batalkan Pesanan',
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: isDark ? 0.18 : 0.09),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(Icons.close_rounded, size: 16, color: isDark ? const Color(0xFFF87171) : AppColors.error),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isPo && onMarkShipped != null) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onMarkShipped,
                              icon: const Icon(Icons.local_shipping_outlined, size: 14),
                              label: const Text('Ada Resi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(color: accent.withValues(alpha: 0.65)),
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onConfirmArrival,
                            icon: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                            label: Text(isPo ? 'Tiba' : 'Terima Barang', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              minimumSize: const Size(0, 34),
                              backgroundColor: isPo ? const Color(0xFF4F46E5) : const Color(0xFF059669),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }

  Widget _pill(String text, Color color, bool isDark) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.18 : 0.10),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      );
}
