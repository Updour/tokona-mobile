import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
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
    final count = activeOrders.length;

    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.035), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, count),
          const SizedBox(height: 12),
          if (activeOrders.isEmpty)
            _buildEmptyState()
          else
            Column(
              children: activeOrders.take(3).map((order) {
                return _buildOrderItem(context, ref, order);
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int count) {
    final isDark = context.isDark;
    final linkColor = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(Icons.local_shipping_rounded, size: 18, color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706)),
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
                    child: Text(
                      'Pesanan Berjalan',
                      style: AppTypography.headingSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.28 : 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$count', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309))),
                    ),
                  ],
                ],
              ),
              Text('PO & pengiriman supplier', style: AppTypography.bodySmall.copyWith(fontSize: 10.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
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
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08), borderRadius: BorderRadius.circular(12)),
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(color: AppColors.surfaceInput, borderRadius: BorderRadius.circular(14)),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.success),
          SizedBox(width: 8),
          Expanded(
            child: Text('Semua pesanan kulakan telah diterima.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(BuildContext context, WidgetRef ref, PurchaseModel p) {
    final isDark = context.isDark;
    final isPo = p.isPreOrder;
    final badgeColor = isPo ? (isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309)) : (isDark ? const Color(0xFF2DD4BF) : AppColors.primary);
    final badgeBg = (isPo ? const Color(0xFFD97706) : AppColors.primary).withValues(alpha: isDark ? 0.24 : 0.12);
    final statusLabel = isPo ? 'PO ${p.poDays ?? 3} Hari' : 'Pengiriman';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.supplierName != null && p.supplierName!.isNotEmpty ? p.supplierName! : p.invoiceNumber,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                CurrencyFormatter.format(p.grandTotal),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(5)),
                  child: Text(statusLabel, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: badgeColor)),
                ),
                if (p.deviceTag != null && p.deviceTag!.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5), border: Border.all(color: AppColors.border)),
                    child: Text(p.deviceTag!, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFF6366F1))),
                  ),
                ],
                if (p.platform != null && p.platform!.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(5)),
                    child: Text(p.platform!, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Color(0xFF6D28D9))),
                  ),
                ],
                if (p.trackingNumber != null && p.trackingNumber!.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Builder(
                    builder: (context) {
                      final raw = p.trackingNumber!.trim();
                      final b = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(raw);
                      final courier = b?.group(1)?.trim() ?? 'J&T';
                      final waybill = b?.group(2)?.trim() ?? raw;

                      return InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: waybill));
                          AppToast.showSuccess(context, 'No. resi disalin');
                        },
                        borderRadius: BorderRadius.circular(5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(courier, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Color(0xFF0284C7))),
                              const SizedBox(width: 4),
                              Text(
                                waybill,
                                style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFF15803D), fontFamily: 'monospace'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  p.items.isNotEmpty ? p.items.map((i) => '${i.quantity.toStringAsFixed(0)} ${i.unitName}').join(', ') : 'No: ${p.invoiceNumber}',
                  style: AppTypography.bodySmall.copyWith(fontSize: 11, color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _handleConfirmArrival(context, ref, p),
                icon: const Icon(Icons.check_rounded, size: 13),
                label: const Text('Terima', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  minimumSize: const Size(0, 28),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

