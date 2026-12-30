import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/dashboard/presentation/widgets/beranda_active_order_tile.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_sheet.dart';

class BerandaActiveOrdersCard extends ConsumerWidget {
  const BerandaActiveOrdersCard({super.key});

  Future<void> _handleConfirmArrival(BuildContext context, WidgetRef ref, PurchaseModel p) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Konfirmasi Barang Tiba',
      message: 'Paket ${p.invoiceNumber} sudah tiba di toko? Stok barang otomatis bertambah.',
      confirmText: 'Ya, Terima Barang',
      icon: Icons.inventory_2_outlined,
    );
    if (confirmed == true && context.mounted) {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) await ref.read(activeOrdersProvider.notifier).confirmReceived(p.id, storeId);
      if (context.mounted) AppToast.showSuccess(context, 'Stok barang berhasil ditambahkan ke inventaris');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeOrders = ref.watch(activeOrdersProvider);
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, activeOrders.length),
          const SizedBox(height: 12),
          if (activeOrders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13)),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 16, color: isDark ? const Color(0xFF4ADE80) : AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Semua pesanan kulakan sudah diterima.', style: TextStyle(fontSize: 11.5, color: context.textSub, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            )
          else
            Column(
              children: activeOrders
                  .take(3)
                  .map((order) => BerandaActiveOrderTile(order: order, onConfirmArrival: () => _handleConfirmArrival(context, ref, order)))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int count) {
    final isDark = context.isDark;
    final linkColor = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.local_shipping_rounded, size: 17, color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text('Pesanan Berjalan', style: AppTypography.headingSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.26 : 0.13), borderRadius: BorderRadius.circular(9)),
                      child: Text('$count', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309))),
                    ),
                  ],
                ],
              ),
              Text('Estimasi tiba & status paket', style: TextStyle(fontSize: 10.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              IncomingOrdersSheet.show(context);
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08), borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Semua', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: linkColor)),
                Icon(Icons.chevron_right_rounded, size: 14, color: linkColor),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}
