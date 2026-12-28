import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/product/presentation/widgets/quick_stock_hpp_sheet.dart';

class PurchaseHppProjectionCard extends ConsumerWidget {
  final ProductModel product;
  final ProductUnitModel? selectedUnit;
  final double quantity;
  final double unitCost;

  const PurchaseHppProjectionCard({
    super.key,
    required this.product,
    required this.selectedUnit,
    required this.quantity,
    required this.unitCost,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final factor = selectedUnit?.conversionFactor ?? 1.0;
    final addedBase = quantity * factor;
    final incomingBaseCost = factor > 0 ? unitCost / factor : unitCost;

    final prefs = ref.watch(appPreferencesProvider);
    final newStock = product.stockBase + addedBase;
    double projectedHpp = product.baseCostPrice;
    if (newStock > 0 && addedBase > 0) {
      final existingValue = product.stockBase > 0 ? (product.stockBase * product.baseCostPrice) : 0.0;
      final incomingValue = addedBase * incomingBaseCost;
      final rawHpp = (existingValue + incomingValue) / newStock;
      projectedHpp = (rawHpp + prefs.calculateRounding(rawHpp)).roundToDouble();
    }

    final hppIncreased = unitCost > 0 && projectedHpp > product.baseCostPrice + 1;
    final newMarginPct = projectedHpp > 0 && product.baseSellingPrice > 0
        ? ((product.baseSellingPrice - projectedHpp) / projectedHpp) * 100
        : 0.0;
    final isThinMargin = unitCost > 0 && product.baseSellingPrice > 0 && newMarginPct < 10;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.isDark ? Colors.white12 : AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('HPP Modal Saat Ini', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                    const SizedBox(height: 2),
                    Text(currency.format(product.baseCostPrice), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textMain)),
                  ],
                ),
              ),
              Container(
                height: 26,
                width: 1,
                color: context.isDark ? Colors.white12 : AppColors.border,
                margin: const EdgeInsets.symmetric(horizontal: 10),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Estimasi HPP Baru', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                    const SizedBox(height: 2),
                    Text(
                      currency.format(projectedHpp),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: hppIncreased ? const Color(0xFFD97706) : context.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hppIncreased || isThinMargin) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: (newMarginPct <= 0 ? AppColors.error : const Color(0xFFD97706)).withValues(alpha: context.isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.trending_up_rounded, size: 14, color: newMarginPct <= 0 ? AppColors.error : const Color(0xFFD97706)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      hppIncreased
                          ? 'HPP naik • Margin baru ${newMarginPct.toStringAsFixed(1)}%'
                          : 'Margin tipis (${newMarginPct.toStringAsFixed(1)}%)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: newMarginPct <= 0 ? AppColors.error : (context.isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309)),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      final storeId = ref.read(authProvider).currentStore?.id;
                      if (storeId == null) return;
                      QuickStockHppSheet.show(
                        context,
                        product: product,
                        initialTab: 1,
                        onQuickEditPrice: (newCost, newSell) => ref.read(productListProvider.notifier).updatePrices(product.id, storeId, newCost, newSell),
                      );
                    },
                    child: Text(
                      'Atur Harga',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.primaryColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
