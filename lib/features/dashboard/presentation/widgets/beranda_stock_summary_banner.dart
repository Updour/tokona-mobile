import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/modern_animations.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class BerandaStockSummaryBanner extends ConsumerWidget {
  final ValueChanged<int>? onNavigateTab;

  const BerandaStockSummaryBanner({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productListProvider).products;
    final reportVal = ref.watch(reportControllerProvider).summary.totalStockValuation;
    final totalSku = products.length;
    final totalUnits = products.fold<double>(0.0, (acc, p) => acc + (p.stockBase > 0 ? p.stockBase : 0));
    final fallbackVal = products.fold<double>(0.0, (acc, p) => acc + (p.stockBase > 0 ? p.stockBase * p.baseCostPrice : 0));
    final potentialRev = products.fold<double>(0.0, (acc, p) => acc + (p.stockBase > 0 ? p.stockBase * p.baseSellingPrice : 0));
    final stockValue = reportVal > 0 ? reportVal : fallbackVal;
    final estProfit = (potentialRev - stockValue).clamp(0.0, double.infinity);
    final estMarginPct = potentialRev > 0 ? (estProfit / potentialRev) * 100 : 0.0;
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669);

    return BouncyTap(
      onTap: () => onNavigateTab?.call(1),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 0.9),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.10), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.warehouse_outlined, size: 19, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _col(context, 'Produk', '$totalSku SKU', context.textMain)),
                      Container(width: 1, height: 26, color: border),
                      Expanded(child: _col(context, 'Total Stok', totalUnits.toStringAsFixed(0), context.textMain)),
                      Container(width: 1, height: 26, color: border),
                      Expanded(flex: 2, child: _col(context, 'Nilai Aset', CurrencyFormatter.format(stockValue), accent)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 17, color: context.textSub),
              ],
            ),
            if (potentialRev > 0) ...[
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: border, width: 0.8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_graph_rounded, size: 14, color: green),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Potensi jual ${CurrencyFormatter.format(potentialRev)}',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: context.textSub),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: green.withValues(alpha: isDark ? 0.20 : 0.11), borderRadius: BorderRadius.circular(7)),
                      child: Text(
                        'Est. +${CurrencyFormatter.format(estProfit)} (${estMarginPct.toStringAsFixed(0)}%)',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: green),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _col(BuildContext context, String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      );
}
