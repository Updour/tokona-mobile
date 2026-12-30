import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_item_model.dart';

class SaleDetailItemTile extends StatelessWidget {
  final SaleItemModel item;
  final VoidCallback? onReturn;

  const SaleDetailItemTile({super.key, required this.item, this.onReturn});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF4ADE80) : AppColors.success;
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final unitModal = item.costPrice * item.conversionFactor;
    final marginPct = item.sellingPrice > 0 ? ((item.sellingPrice - unitModal) / item.sellingPrice) * 100 : 0.0;
    final qtyLabel = item.quantity % 1 == 0 ? item.quantity.toInt().toString() : item.quantity.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${qtyLabel}x',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: accent),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName ?? 'Produk',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: context.textMain),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$qtyLabel × ${CurrencyFormatter.format(item.sellingPrice)} / ${item.unitName}',
                      style: TextStyle(fontSize: 11, color: context.textSub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.format(item.subtotal),
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain),
                  ),
                  if (item.totalProfit > 0)
                    Text(
                      '+${CurrencyFormatter.format(item.totalProfit)}',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: green),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: border, width: 0.8),
                ),
                child: Text(
                  'Modal ${CurrencyFormatter.format(unitModal)}',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSub),
                ),
              ),
              if (unitModal > 0 && item.sellingPrice > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: (marginPct >= 0 ? AppColors.success : AppColors.error).withValues(alpha: isDark ? 0.20 : 0.10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    'Margin ${marginPct.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: marginPct >= 0 ? green : AppColors.error),
                  ),
                ),
              ],
              const Spacer(),
              if (onReturn != null)
                InkWell(
                  onTap: onReturn,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: amber.withValues(alpha: isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: amber.withValues(alpha: 0.35), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.assignment_return_outlined, size: 12, color: amber),
                        const SizedBox(width: 4),
                        Text('Retur', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: amber)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
