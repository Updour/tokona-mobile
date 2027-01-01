import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/repositories/purchase_repository.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/edit_purchase_items_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_detail_actions.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_detail_item_tile.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_detail_return_banner.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_detail_proof_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_financial_summary_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_return_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_tracking_section.dart';

class PurchaseDetailSheet extends ConsumerWidget {
  final PurchaseModel purchase;

  const PurchaseDetailSheet({super.key, required this.purchase});

  static Future<void> show(BuildContext context, PurchaseModel purchase) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PurchaseDetailSheet(purchase: purchase),
      );

  Future<void> _handleConfirmArrival(BuildContext context, WidgetRef ref) async {
    final isCo = purchase.isCoOrder;
    final message = isCo && !purchase.addToStock
        ? 'Paket ${purchase.invoiceNumber} tiba di mitra? Stok toko tidak berubah.'
        : 'Paket ${purchase.invoiceNumber} sudah tiba? Stok otomatis bertambah.';
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Konfirmasi Terima',
      message: message,
      confirmText: 'Ya, Terima',
      icon: Icons.inventory_2_outlined,
    );
    if (confirmed == true && context.mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      await ref.read(purchaseRepositoryProvider).confirmReceived(purchase.id);
      if (!context.mounted) return;
      if (sId != null) {
        ref.read(productListProvider.notifier).loadProducts(sId);
        ref.read(purchaseControllerProvider.notifier).loadPurchases(sId);
      }
      AppToast.showSuccess(context, isCo && !purchase.addToStock ? 'Co-Order selesai' : 'Stok berhasil ditambahkan');
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleRevertToShipping(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Kembalikan ke Pengiriman?',
      message: 'Status ${purchase.invoiceNumber} dikembalikan ke OTW dan stok disesuaikan.',
      confirmText: 'Ya, Kembalikan',
      icon: Icons.undo_rounded,
    );
    if (confirmed == true && context.mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      if (sId != null) {
        final ok = await ref.read(purchaseControllerProvider.notifier).revertToShipping(purchase.id, sId);
        if (context.mounted) {
          ok ? AppToast.showSuccess(context, 'Kembali ke status pengiriman') : AppToast.showError(context, 'Gagal mengubah status');
          if (ok) Navigator.of(context).pop();
        }
      }
    }
  }

  Future<void> _handleCancel(BuildContext context, WidgetRef ref) async {
    final ok = await AppDialog.showConfirmation(
      context,
      title: 'Batalkan Pembelian',
      message: 'Faktur ${purchase.invoiceNumber} akan dibatalkan dan dikeluarkan dari laporan.',
      confirmText: 'Ya, Batalkan',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );
    if (ok == true && context.mounted) {
      await ref.read(activeOrdersProvider.notifier).cancelOrder(purchase.id, purchase.storeId);
      await ref.read(purchaseControllerProvider.notifier).loadPurchases(purchase.storeId);
      if (context.mounted) {
        Navigator.of(context).pop();
        AppToast.showSuccess(context, 'Pembelian dibatalkan');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.14), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(13)),
                  child: Icon(Icons.receipt_long_rounded, color: accent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Detail Pembelian', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(purchase.invoiceNumber, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                InkWell(
                  onTap: () => EditPurchaseItemsSheet.show(context, purchase),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10), borderRadius: BorderRadius.circular(10), border: Border.all(color: accent.withValues(alpha: 0.35))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.edit_outlined, size: 15, color: accent),
                      const SizedBox(width: 4),
                      Text('Edit Faktur', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
                    ]),
                  ),
                ),
                const SizedBox(width: 6),
                _hdrBtn(Icons.close_rounded, context.textSub, context.subtleBg, 'Tutup', () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildInfoCard(context, ref, dateFormat),
                  const SizedBox(height: 14),
                  _buildItemsSection(context, accent),
                  const SizedBox(height: 14),
                  PurchaseFinancialSummaryCard(purchase: purchase),
                  if (purchase.notes != null && purchase.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Catatan', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
                        const SizedBox(height: 3),
                        Text(purchase.notes!, style: TextStyle(fontSize: 12, color: context.textMain)),
                      ]),
                    ),
                  ],
                  PurchaseDetailProofCard(imagePath: purchase.imagePath),
                  if (purchase.isReceived) PurchaseDetailReturnBanner(purchaseId: purchase.id),
                  if (!purchase.isCancelled && !purchase.isReceived) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _handleCancel(context, ref),
                      icon: Icon(Icons.cancel_outlined, size: 16, color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
                      label: Text('Batalkan Faktur', style: TextStyle(color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626), fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ),
                  ],
                ],
              ),
            ),
            if (purchase.isPreOrder || purchase.isShipping) ...[
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => _handleConfirmArrival(context, ref),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('Terima Barang', style: TextStyle(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ] else if (purchase.isReceived) ...[
              const SizedBox(height: 10),
              PurchaseDetailReceivedActions(purchase: purchase, onRevertToShipping: () => _handleRevertToShipping(context, ref),
                onOpenReturn: () async {
                  final ok = await PurchaseReturnSheet.show(context, purchase);
                  if (ok == true && context.mounted) {
                    ref.read(purchaseControllerProvider.notifier).loadPurchases(purchase.storeId);
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _hdrBtn(IconData icon, Color color, Color bg, String tip, VoidCallback onTap) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(11), child: Tooltip(message: tip, child: SizedBox(width: 36, height: 36, child: Icon(icon, color: color, size: 19)))),
      );

  Widget _buildInfoCard(BuildContext context, WidgetRef ref, DateFormat dateFormat) {
    final isDark = context.isDark;
    final p = purchase;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          _infoRow(context, 'Tanggal', dateFormat.format(p.createdAt)),
          _gap,
          _infoRow(context, 'No. Faktur', p.invoiceNumber, copyable: true),
          _gap,
          _infoRow(context, 'Supplier', p.supplierName ?? 'Tanpa Nama'),
          _gap,
          _infoRow(context, 'Saluran', p.isCoOrder ? 'Co-Order (${p.coPartner ?? "Mitra"})' : (p.isOnline ? 'Online (${p.platform ?? "Marketplace"})' : 'Offline')),
          if (p.isCoOrder && p.coProfit > 0) ...[_gap, _infoRow(context, 'Laba Mitra', '+${CurrencyFormatter.format(p.coProfit)}')],
          if (p.isCoOrder) ...[_gap, _infoRow(context, 'Stok Toko', p.addToStock ? 'Masuk Stok' : 'Stok Mitra')],
          if (p.deviceTag != null && p.deviceTag!.isNotEmpty) ...[_gap, _infoRow(context, 'Device', p.deviceTag!)],
          if (p.paymentAccount != null && p.paymentAccount!.trim().isNotEmpty) ...[_gap, _infoRow(context, 'Pembayaran', p.paymentAccount!)],
          if (p.trackingNumber != null && p.trackingNumber!.isNotEmpty) ...[_gap, PurchaseTrackingSection(rawTracking: p.trackingNumber!, onConfirmArrival: () => _handleConfirmArrival(context, ref))],
          if (p.estimatedArrival != null) ...[
            _gap,
            _infoRow(context, 'Estimasi Tiba', p.estimatedArrivalEnd != null ? '${DateFormat('dd MMM').format(p.estimatedArrival!)}–${DateFormat('dd MMM yyyy').format(p.estimatedArrivalEnd!)}' : DateFormat('dd MMM yyyy').format(p.estimatedArrival!)),
          ],
          if (p.isAutoReceived) ...[_gap, _infoRow(context, 'Penerimaan', 'Otomatis')],
        ],
      ),
    );
  }

  static const _gap = SizedBox(height: 7);

  Widget _infoRow(BuildContext context, String label, String value, {bool copyable = false}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: context.textSub)),
          const SizedBox(width: 8),
          Flexible(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
              if (copyable) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () { Clipboard.setData(ClipboardData(text: value)); AppToast.showSuccess(context, '$label disalin'); },
                  child: Icon(Icons.copy_rounded, size: 13, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                ),
              ],
            ]),
          ),
        ],
      );

  Widget _buildItemsSection(BuildContext context, Color accent) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Barang (${purchase.items.length})', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain)),
            InkWell(
              onTap: () => EditPurchaseItemsSheet.show(context, purchase),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(children: [
                  Icon(Icons.add_circle_outline_rounded, size: 13, color: accent),
                  const SizedBox(width: 4),
                  Text('Edit', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          ...purchase.items.map((item) => PurchaseDetailItemTile(item: item)),
        ],
      );
}
