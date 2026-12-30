import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';

class SaleHistoryCard extends StatelessWidget {
  final SaleModel sale;
  final VoidCallback onTap;

  const SaleHistoryCard({super.key, required this.sale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final isVoid = sale.isVoided;
    final isPending = sale.status.toUpperCase() == 'PENDING_TRANSFER';
    final statusColor = isVoid ? AppColors.error : (isPending ? const Color(0xFFD97706) : AppColors.success);
    final border = isVoid ? AppColors.error.withValues(alpha: 0.32) : (isDark ? Colors.white10 : const Color(0xFFE2E8F0));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: (isVoid ? AppColors.error : (isPending ? const Color(0xFFF59E0B) : AppColors.primary)).withValues(alpha: isDark ? 0.20 : 0.11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isVoid ? Icons.cancel_outlined : (isPending ? Icons.schedule_rounded : Icons.receipt_long_rounded),
                        size: 16.5,
                        color: isVoid ? AppColors.error : (isPending ? const Color(0xFFF59E0B) : (isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sale.invoiceNumber, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(dateFormat.format(sale.createdAt), style: TextStyle(fontSize: 10.5, color: context.textSub)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: statusColor.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        isVoid ? 'BATAL' : (isPending ? 'MENUNGGU' : 'SELESAI'),
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: isDark ? Color.lerp(statusColor, Colors.white, 0.22)! : statusColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sale.customerName != null && sale.customerName!.isNotEmpty) ...[
                            Row(
                              children: [
                                Icon(Icons.person_outline_rounded, size: 13, color: context.textSub),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    sale.customerPhone != null && sale.customerPhone!.isNotEmpty ? '${sale.customerName} (${sale.customerPhone})' : sale.customerName!,
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textMain),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text('${sale.items.length} jenis • ${sale.totalItemQuantity.toStringAsFixed(0)} item', style: TextStyle(fontSize: 11, color: context.textSub)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          CurrencyFormatter.format(sale.finalAmount),
                          style: AppTypography.headingSmall.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: isVoid ? context.textSub : (isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                            decoration: isVoid ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(6)),
                              child: Text(sale.paymentMethod, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: context.textSub)),
                            ),
                            if (!isVoid && sale.totalProfit > 0) ...[
                              const SizedBox(width: 5),
                              Text('+${CurrencyFormatter.format(sale.totalProfit)}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF4ADE80) : AppColors.success)),
                            ],
                          ],
                        ),
                      ],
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
