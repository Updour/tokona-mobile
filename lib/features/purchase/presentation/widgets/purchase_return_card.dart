import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';

class PurchaseReturnCard extends StatelessWidget {
  final PurchaseReturnModel item;
  final VoidCallback? onTap;
  final VoidCallback? onInputTracking;
  final VoidCallback? onMarkRefunded;

  const PurchaseReturnCard({
    super.key,
    required this.item,
    this.onTap,
    this.onInputTracking,
    this.onMarkRefunded,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final statusColor = item.isCompleted
        ? AppColors.success
        : (item.isRejected
            ? AppColors.error
            : (item.status == PurchaseReturnStatus.shippedBack || item.status == PurchaseReturnStatus.approved
                ? const Color(0xFF3B82F6)
                : AppColors.warning));
    final shipLeft = item.shipDaysRemaining;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: item.isCompleted ? AppColors.success.withValues(alpha: 0.4) : border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(spacing: 6, runSpacing: 4, children: [
                  _pill(item.returnType.label, isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                  _pill(item.status.label, statusColor),
                  if (item.autoRefunded) _pill('Auto-Cair', AppColors.success),
                ]),
              ),
              Text(
                CurrencyFormatter.format(item.refundAmount),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: item.isCompleted ? AppColors.success : AppColors.error),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('${item.invoiceNumber} • ${item.platform ?? item.supplierName ?? "Supplier"}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
          const SizedBox(height: 2),
          Text(
            '${item.reason} • ${DateFormat('dd MMM yyyy, HH:mm').format(item.createdAt)}',
            style: TextStyle(fontSize: 11, color: context.textSub),
          ),
          if (item.items.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.items.map((e) => '${e.productName} (${e.qtyBase.toStringAsFixed(0)} ${e.unitName})').join(', '),
              style: TextStyle(fontSize: 11.5, color: context.textMain),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (item.returnTrackingNumber != null && item.returnTrackingNumber!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Resi Balik: ${item.returnTrackingNumber}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB))),
          ] else if (shipLeft != null && item.isGoodsReturn && item.isPending) ...[
            const SizedBox(height: 6),
            Text(
              shipLeft >= 0 ? 'Batas kirim balik: $shipLeft hari lagi' : 'Melewati batas kirim balik',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: shipLeft >= 0 ? AppColors.warning : AppColors.error),
            ),
          ],
          if (item.isPending) ...[
            const SizedBox(height: 10),
            Row(children: [
              if (item.isGoodsReturn && onInputTracking != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onInputTracking,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      side: BorderSide(color: border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(item.returnTrackingNumber == null ? 'Isi Resi Balik' : 'Ubah Resi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (onMarkRefunded != null)
                Expanded(
                  child: ElevatedButton(
                    onPressed: onMarkRefunded,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Tandai Dana Masuk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ],
        ],
      ),
      ),
    );
  }

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      );
}
