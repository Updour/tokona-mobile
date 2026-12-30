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
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final modalColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final costRatio = potentialRev > 0 ? (stockValue / potentialRev).clamp(0.0, 1.0) : 0.0;
    final costFlex = (costRatio * 1000).round().clamp(0, 1000);
    final profitFlex = (1000 - costFlex).clamp(0, 1000);

    return BouncyTap(
      onTap: () => onNavigateTab?.call(1),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF13222F), const Color(0xFF0F2625)]
                : [const Color(0xFFF0FDFA), Colors.white],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (isDark ? accent : AppColors.primary).withValues(alpha: isDark ? 0.24 : 0.16),
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppColors.primary).withValues(alpha: isDark ? 0.28 : 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'POTENSI JUAL STOK',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : AppColors.primary).withValues(alpha: isDark ? 0.08 : 0.09),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$totalSku SKU • ${totalUnits.toStringAsFixed(0)} stok',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? Colors.white70 : AppColors.primaryDark),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 13, color: isDark ? Colors.white54 : AppColors.primaryDark),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      CurrencyFormatter.format(potentialRev > 0 ? potentialRev : stockValue),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: context.textMain,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                ),
                if (potentialRev > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Margin ${estMarginPct.toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: green),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 7,
                child: potentialRev > 0
                    ? Row(
                        children: [
                          if (costFlex > 0)
                            Expanded(flex: costFlex, child: Container(color: modalColor)),
                          if (costFlex > 0 && profitFlex > 0)
                            const SizedBox(width: 2),
                          if (profitFlex > 0)
                            Expanded(flex: profitFlex, child: Container(color: green)),
                        ],
                      )
                    : Container(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _legendItem(context, modalColor, 'Aset Modal', CurrencyFormatter.format(stockValue)),
                const Spacer(),
                _legendItem(
                  context,
                  green,
                  'Est. Laba',
                  '+${CurrencyFormatter.format(estProfit)}',
                  valueColor: green,
                  alignEnd: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(
    BuildContext context,
    Color dotColor,
    String label,
    String value, {
    Color? valueColor,
    bool alignEnd = false,
  }) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSub)),
              Text(
                value,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: valueColor ?? context.textMain),
              ),
            ],
          ),
        ],
      );
}
