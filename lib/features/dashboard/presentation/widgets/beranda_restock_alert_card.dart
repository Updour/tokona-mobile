import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class BerandaRestockAlertCard extends ConsumerWidget {
  const BerandaRestockAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productListProvider).products;
    final topIds = ref.watch(reportControllerProvider).topProducts.map((e) => e.productId).toSet();

    final lowStock = products.where((p) => p.stockBase <= p.minStockAlert).toList()
      ..sort((a, b) {
        final aTop = topIds.contains(a.id) ? 0 : 1;
        final bTop = topIds.contains(b.id) ? 0 : 1;
        if (aTop != bTop) return aTop.compareTo(bTop);
        return a.stockBase.compareTo(b.stockBase);
      });

    if (lowStock.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined, color: Color(0xFFD97706), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Perlu Restok Segera (${lowStock.length})',
                  style: AppTypography.headingSmall.copyWith(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...lowStock.take(3).map((p) {
            final isTop = topIds.contains(p.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isTop)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('Laris', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFFB45309))),
                    ),
                  Text(
                    'Sisa ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit}',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFDC2626)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
