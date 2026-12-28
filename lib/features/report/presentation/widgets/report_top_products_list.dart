import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/domain/models/top_product_model.dart';

class ReportTopProductsList extends StatelessWidget {
  final List<TopProductModel> items;

  const ReportTopProductsList({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, color: context.textSub, size: 28),
            const SizedBox(height: 6),
            Text(
              'Belum Ada Penjualan Produk',
              style: AppTypography.labelMedium.copyWith(color: context.textMain, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              'Produk terlaris akan tampil otomatis setelah ada transaksi kasir.',
              style: AppTypography.bodySmall.copyWith(fontSize: 10.5, color: context.textSub),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final maxQty = items.first.quantitySold > 0 ? items.first.quantitySold : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Produk Terlaris', style: AppTypography.labelMedium.copyWith(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${items.length} Item', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final product = entry.value;
            final ratio = (product.quantitySold / maxQty).clamp(0.05, 1.0);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildRankBadge(context, index + 1),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.productName,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: context.textMain),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (product.category != null && product.category!.isNotEmpty)
                              Text(
                                product.category!,
                                style: TextStyle(fontSize: 10, color: context.textSub),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${product.quantitySold.toStringAsFixed(0)} Terjual',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5, color: context.primaryColor),
                          ),
                          Text(
                            CurrencyFormatter.format(product.revenue),
                            style: TextStyle(fontSize: 10.5, color: context.textSub),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 4.5,
                      backgroundColor: context.subtleBg,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        index == 0 ? context.primaryColor : const Color(0xFF6366F1),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRankBadge(BuildContext context, int rank) {
    Color bg = context.subtleBg;
    Color fg = context.textSub;

    if (rank == 1) {
      bg = const Color(0xFFF59E0B).withValues(alpha: context.isDark ? 0.22 : 0.14);
      fg = const Color(0xFFD97706);
    } else if (rank == 2) {
      bg = const Color(0xFF64748B).withValues(alpha: context.isDark ? 0.24 : 0.14);
      fg = context.textMain;
    } else if (rank == 3) {
      bg = const Color(0xFFEA580C).withValues(alpha: context.isDark ? 0.22 : 0.14);
      fg = const Color(0xFFEA580C);
    }

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        '$rank',
        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}
