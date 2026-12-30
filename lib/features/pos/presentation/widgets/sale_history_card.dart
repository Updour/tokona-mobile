import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';

class SaleHistoryCard extends StatelessWidget {
  final SaleModel sale;
  final VoidCallback onTap;

  const SaleHistoryCard({super.key, required this.sale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final df = DateFormat('dd MMM • HH:mm');
    final isVoid = sale.isVoided;
    final isPending = sale.status.toUpperCase() == 'PENDING_TRANSFER';
    final statusColor = isVoid
        ? (isDark ? const Color(0xFFF87171) : AppColors.error)
        : (isPending ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706)) : (isDark ? const Color(0xFF34D399) : const Color(0xFF059669)));
    final border = isVoid ? AppColors.error.withValues(alpha: 0.30) : (isDark ? Colors.white10 : const Color(0xFFE2E8F0));
    final subtitleParts = [
      df.format(sale.createdAt),
      sale.paymentMethod,
      '${sale.totalItemQuantity.toStringAsFixed(0)} item',
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 3.5,
                  height: 38,
                  decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(99)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              sale.customerName != null && sale.customerName!.isNotEmpty ? sale.customerName! : sale.invoiceNumber,
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(color: statusColor.withValues(alpha: isDark ? 0.18 : 0.11), borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              isVoid ? 'BATAL' : (isPending ? 'MENUNGGU' : 'LUNAS'),
                              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: statusColor, letterSpacing: 0.3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitleParts.join(' • '),
                        style: TextStyle(fontSize: 10.5, color: context.textSub),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(sale.finalAmount),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: isVoid ? context.textSub : context.textMain,
                        decoration: isVoid ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (!isVoid && sale.totalProfit > 0)
                      Text(
                        '+${CurrencyFormatter.format(sale.totalProfit)}',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669)),
                      )
                    else
                      Text(
                        sale.invoiceNumber,
                        style: TextStyle(fontSize: 9.5, color: context.textSub),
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
}
