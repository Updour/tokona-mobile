import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';

class ProductDetailPricingCard extends StatelessWidget {
  final ProductModel product;

  const ProductDetailPricingCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final blue = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    final totalCost = product.stockBase * product.baseCostPrice;
    final totalRevenue = product.stockBase * product.baseSellingPrice;
    final totalProfit = product.stockBase * product.marginPerBaseUnit;
    final marginOk = product.marginPerBaseUnit >= 0;
    final marginColor = marginOk ? green : red;
    final stockStr = product.stockBase % 1 == 0
        ? product.stockBase.toInt().toString()
        : product.stockBase.toStringAsFixed(1);
    final costRatio = product.baseSellingPrice > 0
        ? (product.baseCostPrice / product.baseSellingPrice).clamp(0.0, 1.0)
        : 0.0;
    final costFlex = (costRatio * 1000).round().clamp(0, 1000);
    final profitFlex = (1000 - costFlex).clamp(0, 1000);

    return Container(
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
        border: Border.all(color: (isDark ? accent : AppColors.primary).withValues(alpha: isDark ? 0.22 : 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'HARGA & MARGIN',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: marginColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Margin ${marginOk ? '+' : ''}${product.marginPercentage.toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: marginColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _metricCol(context, 'Jual / ${product.baseUnit}', CurrencyFormatter.format(product.baseSellingPrice), context.textMain)),
              Container(width: 1, height: 30, color: border),
              Expanded(child: _metricCol(context, 'HPP Modal', CurrencyFormatter.format(product.baseCostPrice), blue)),
              Container(width: 1, height: 30, color: border),
              Expanded(child: _metricCol(context, 'Laba Kotor', '${marginOk ? '+' : ''}${CurrencyFormatter.format(product.marginPerBaseUnit)}', marginColor)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 6,
              child: product.baseSellingPrice > 0
                  ? Row(
                      children: [
                        if (costFlex > 0) Expanded(flex: costFlex, child: Container(color: blue)),
                        if (costFlex > 0 && profitFlex > 0) const SizedBox(width: 2),
                        if (profitFlex > 0) Expanded(flex: profitFlex, child: Container(color: marginColor)),
                      ],
                    )
                  : Container(color: border),
            ),
          ),
          const SizedBox(height: 13),
          Divider(height: 1, color: border),
          const SizedBox(height: 11),
          Row(
            children: [
              Text('Valuasi Stok ($stockStr ${product.baseUnit})', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textSub)),
              const Spacer(),
              Text(CurrencyFormatter.format(totalRevenue), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _dotLegend(context, blue, 'Modal Stok', CurrencyFormatter.format(totalCost)),
              const Spacer(),
              _dotLegend(context, marginColor, 'Est. Laba Total', '${totalProfit >= 0 ? '+' : ''}${CurrencyFormatter.format(totalProfit)}', valueColor: marginColor, alignEnd: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricCol(BuildContext context, String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
            ),
          ],
        ),
      );

  Widget _dotLegend(BuildContext context, Color dot, String label, String value, {Color? valueColor, bool alignEnd = false}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 9.5, color: context.textSub, fontWeight: FontWeight.w600)),
              Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: valueColor ?? context.textMain)),
            ],
          ),
        ],
      );
}
