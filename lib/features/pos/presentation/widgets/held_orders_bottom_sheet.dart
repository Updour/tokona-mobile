import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/services/calendar_service.dart';
import 'package:tokona/core/services/whatsapp_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/pos/domain/models/held_cart_model.dart';
import 'package:tokona/features/pos/presentation/controllers/cart_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/held_cart_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_cart_bottom_sheet.dart';

class HeldOrdersBottomSheet extends ConsumerWidget {
  const HeldOrdersBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HeldOrdersBottomSheet(),
    );
  }

  void _restoreOrder(BuildContext context, WidgetRef ref, HeldCartModel order) {
    final activeCart = ref.read(cartProvider);
    if (activeCart.isNotEmpty) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Ganti Keranjang Aktif?'),
          content: Text('Keranjang kasir saat ini memiliki ${activeCart.totalItemCount} barang. Melanjutkan pesanan ini akan menimpa keranjang aktif.', style: AppTypography.bodySmall),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogCtx).pop(), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                _executeRestore(context, ref, order);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Timpa & Buka', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } else {
      _executeRestore(context, ref, order);
    }
  }

  void _executeRestore(BuildContext context, WidgetRef ref, HeldCartModel order) {
    final restored = ref.read(heldCartProvider.notifier).restoreHeldCart(order.id);
    if (restored != null) {
      ref.read(cartProvider.notifier).restoreCart(
        items: restored.items,
        discountAmount: restored.discountAmount,
        customerName: restored.customerName,
        customerPhone: restored.customerPhone,
      );
      Navigator.of(context).pop();
      AppToast.showSuccess(context, 'Pesanan ${restored.customerName ?? 'pelanggan'} dimuat kembali');
      PosCartBottomSheet.show(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heldOrders = ref.watch(heldCartProvider);
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 12),
          _buildHeader(context, heldOrders.length),
          Divider(height: 22, color: border),
          if (heldOrders.isEmpty)
            _buildEmptyState(context)
          else
            Expanded(
              child: ListView.separated(
                itemCount: heldOrders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _buildOrderItemTile(context, ref, heldOrders[index], currency),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int count) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withValues(alpha: context.isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.bookmark_added_rounded, color: Color(0xFFF59E0B), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pesanan Ditahan', style: AppTypography.headingSmall.copyWith(fontSize: 16, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('$count pesanan stok diamankan', style: AppTypography.bodySmall.copyWith(fontSize: 11.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close_rounded, size: 20, color: context.textSub),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 46, color: context.textSub.withValues(alpha: 0.6)),
            const SizedBox(height: 10),
            Text('Belum Ada Pesanan Ditahan', style: AppTypography.labelMedium.copyWith(color: context.textMain)),
            const SizedBox(height: 4),
            Text('Gunakan tombol Tahan di keranjang kasir untuk memarkir pesanan', style: AppTypography.bodySmall.copyWith(color: context.textSub), textAlign: TextAlign.center),
          ],
        ),
      );

  Widget _buildOrderItemTile(BuildContext context, WidgetRef ref, HeldCartModel order, NumberFormat currency) {
    final isDark = context.isDark;
    final isDelivery = order.deliveryMethod == 'delivery';
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        order.customerName ?? 'Pelanggan Umum',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (isDelivery ? const Color(0xFFD97706) : AppColors.primary).withValues(alpha: isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(isDelivery ? Icons.two_wheeler_rounded : Icons.storefront_rounded, size: 11, color: isDelivery ? amber : accent),
                          const SizedBox(width: 3),
                          Text(
                            isDelivery ? 'Dianterin' : 'Ambil Toko',
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: isDelivery ? amber : accent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (order.plannedDate != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event_rounded, size: 12, color: amber),
                      const SizedBox(width: 3),
                      Text(
                        DateFormat('d MMM', 'id_ID').format(order.plannedDate!),
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: amber),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (order.note != null && order.note!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(order.note!, style: TextStyle(fontSize: 11, color: context.textSub, fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 6),
          Text(
            '${order.totalItemCount} jenis (${order.totalQuantity.toStringAsFixed(0)} pcs) • ${currency.format(order.finalAmount)}',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent),
            maxLines: 1, overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (order.customerPhone != null && order.customerPhone!.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF10B981), size: 18),
                  tooltip: 'Hubungi WA',
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: const EdgeInsets.all(4),
                  onPressed: () {
                    final method = isDelivery ? 'diantar' : 'diambil di toko/rumah';
                    final msg = 'Halo Kak ${order.customerName ?? ""}, barang pesanannya di Tokona sudah siap $method ya!';
                    WhatsAppService.sendReceipt(phone: order.customerPhone!, message: msg);
                  },
                ),
              if (order.plannedDate != null)
                IconButton(
                  icon: Icon(Icons.calendar_month_outlined, color: amber, size: 18),
                  tooltip: 'Simpan ke Kalender',
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: const EdgeInsets.all(4),
                  onPressed: () {
                    CalendarService.addEventToCalendar(
                      title: 'Pesanan: ${order.customerName ?? "Pelanggan"} (${order.deliveryMethodLabel})',
                      description: 'Barang: ${order.items.map((i) => i.product.name).join(", ")}',
                      plannedDate: order.plannedDate!,
                    );
                  },
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                tooltip: 'Hapus pesanan',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () {
                  ref.read(heldCartProvider.notifier).removeHeldCart(order.id);
                  AppToast.showSuccess(context, 'Pesanan booking dihapus');
                },
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () => _restoreOrder(context, ref, order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Buka', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
