import 'dart:io';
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
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/pos/data/services/sale_adjustment_service.dart';
import 'package:tokona/features/pos/domain/models/sale_item_model.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_receipt_dialog.dart';
import 'package:tokona/features/pos/presentation/widgets/sale_detail_item_tile.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class SaleDetailSheet extends ConsumerWidget {
  final SaleModel sale;

  const SaleDetailSheet({super.key, required this.sale});

  static Future<void> show(BuildContext context, SaleModel sale) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SaleDetailSheet(sale: sale),
    );
  }

  bool get _isPendingTransfer => sale.status.toUpperCase() == 'PENDING_TRANSFER';

  Future<void> _refreshStore(WidgetRef ref, String storeId) async {
    await ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId);
    await ref.read(productListProvider.notifier).loadProducts(storeId);
    await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
    ref.read(reportControllerProvider.notifier).loadReport(storeId);
  }

  Future<void> _handleVoidSale(BuildContext context, WidgetRef ref) async {
    final confirm = await AppDialog.showConfirmation(
      context,
      title: 'Batalkan Transaksi (Void)',
      message: 'Yakin ingin membatalkan nota ${sale.invoiceNumber}? Seluruh barang akan dikembalikan ke stok toko.',
      confirmText: 'Ya, Batalkan',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );
    if (confirm == true && context.mounted) {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId == null) return;
      final ok = await ref.read(saleHistoryControllerProvider.notifier).voidSale(sale.id, storeId);
      if (ok && context.mounted) {
        AppToast.showSuccess(context, 'Transaksi berhasil dibatalkan');
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _handleMarkPaid(BuildContext context, WidgetRef ref) async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    await SaleAdjustmentService.markPendingTransferPaid(saleId: sale.id, storeId: storeId);
    await _refreshStore(ref, storeId);
    if (context.mounted) {
      AppToast.showSuccess(context, 'Nota ${sale.invoiceNumber} ditandai LUNAS');
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleReturnItem(BuildContext context, WidgetRef ref, SaleItemModel item) async {
    final ctrl = TextEditingController(text: '1');
    final qty = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text('Retur ${item.productName ?? "Produk"}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: 'Jumlah retur (maks ${item.quantity.toStringAsFixed(0)} ${item.unitName})', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text.trim())),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706), foregroundColor: Colors.white),
            child: const Text('Retur Item'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (qty == null || qty <= 0 || !context.mounted) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    await SaleAdjustmentService.returnSaleItem(saleId: sale.id, saleItemId: item.id, storeId: storeId, returnQty: qty);
    await _refreshStore(ref, storeId);
    if (context.mounted) {
      AppToast.showSuccess(context, 'Retur berhasil diproses');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormat = DateFormat('dd MMMM yyyy, HH:mm');
    final isVoid = sale.isVoided;
    final borderColor = context.isDark ? const Color(0xFF334155) : AppColors.border;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Detail Nota', style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: sale.invoiceNumber));
                    AppToast.showSuccess(context, 'No. nota disalin');
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(sale.invoiceNumber, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 4),
                    Icon(Icons.copy_rounded, size: 12, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                  ]),
                ),
              ])),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  _buildStatusBanner(context),
                  const SizedBox(height: 12),
                  _buildMetaSection(context, dateFormat, borderColor),
                  const SizedBox(height: 14),
                  Text('RINCIAN BARANG (${sale.items.length})', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5, color: context.textSub, letterSpacing: 0.6)),
                  const SizedBox(height: 8),
                  ...sale.items.map((it) => SaleDetailItemTile(item: it, onReturn: isVoid ? null : () => _handleReturnItem(context, ref, it))),
                  const SizedBox(height: 12),
                  _buildPaymentSummary(context, borderColor),
                  _buildProofPhoto(context, borderColor),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildBottomButtons(context, ref, isVoid),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner(BuildContext context) {
    final isDark = context.isDark;
    if (sale.isVoided) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.error.withValues(alpha: isDark ? 0.18 : 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.error.withValues(alpha: 0.3))),
        child: const Row(children: [
          Icon(Icons.cancel_outlined, color: AppColors.error, size: 20),
          SizedBox(width: 10),
          Expanded(child: Text('Nota ini DIBATALKAN. Stok telah dikembalikan.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error))),
        ]),
      );
    }
    if (_isPendingTransfer) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.2 : 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFD97706).withValues(alpha: 0.4))),
        child: Row(children: [
          const Icon(Icons.schedule_rounded, color: Color(0xFFD97706), size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text('Menunggu Transfer (${sale.paymentMethod})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFD97706)))),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.success.withValues(alpha: isDark ? 0.18 : 0.09), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.success.withValues(alpha: 0.3))),
      child: Row(children: [
        const Icon(Icons.check_circle_outline_rounded, color: AppColors.success, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text('Selesai (${sale.paymentMethod})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success))),
        if (sale.totalProfit > 0) Text('Laba +${CurrencyFormatter.format(sale.totalProfit)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.success)),
      ]),
    );
  }

  Widget _buildProofPhoto(BuildContext context, Color borderColor) {
    if (sale.imagePath == null || sale.imagePath!.trim().isEmpty) return const SizedBox.shrink();
    final file = File(sale.imagePath!);
    if (!file.existsSync()) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.photo_camera_back_outlined, size: 16, color: AppColors.primary), const SizedBox(width: 6), Text('Bukti Bayar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: context.textMain))]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(file, height: 150, width: double.infinity, cacheWidth: 480, fit: BoxFit.cover)),
      ]),
    );
  }

  Widget _buildMetaSection(BuildContext context, DateFormat dateFormat, Color borderColor) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
        child: Column(children: [
          _metaRow(context, 'Waktu', dateFormat.format(sale.createdAt)),
          const SizedBox(height: 6),
          _metaRow(context, 'Pelanggan', sale.customerName?.trim().isNotEmpty == true ? sale.customerName!.trim() : 'Pelanggan Umum'),
          if (sale.customerPhone?.trim().isNotEmpty == true) ...[const SizedBox(height: 6), _metaRow(context, 'Kontak', sale.customerPhone!.trim())],
          const SizedBox(height: 6),
          _metaRow(context, 'Pembayaran', sale.paymentMethod),
          if (sale.notes?.isNotEmpty == true) ...[const SizedBox(height: 6), _metaRow(context, 'Catatan', sale.notes!)],
        ]),
      );

  Widget _metaRow(BuildContext context, String label, String value) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: context.textSub)),
        const SizedBox(width: 8),
        Flexible(child: Text(value, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
      ]);

  Widget _buildPaymentSummary(BuildContext context, Color borderColor) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
        child: Column(children: [
          _metaRow(context, 'Subtotal', CurrencyFormatter.format(sale.totalAmount)),
          if (sale.discountAmount > 0) ...[const SizedBox(height: 6), _metaRow(context, 'Diskon', '-${CurrencyFormatter.format(sale.discountAmount)}')],
          Divider(height: 14, color: borderColor),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Total Akhir', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain)),
            Text(CurrencyFormatter.format(sale.finalAmount), style: AppTypography.headingSmall.copyWith(fontSize: 15.5, fontWeight: FontWeight.w900, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
          ]),
        ]),
      );

  Widget _buildBottomButtons(BuildContext context, WidgetRef ref, bool isVoid) {
    return Row(children: [
      if (!isVoid) ...[
        OutlinedButton.icon(
          onPressed: () => _handleVoidSale(context, ref),
          icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.error),
          label: const Text('Void', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.error)),
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), side: BorderSide(color: AppColors.error.withValues(alpha: 0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
        const SizedBox(width: 8),
      ],
      if (_isPendingTransfer && !isVoid) ...[
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _handleMarkPaid(context, ref),
            icon: const Icon(Icons.check_circle_rounded, size: 16),
            label: const Text('Tandai Lunas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF059669), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          ),
        ),
        const SizedBox(width: 8),
      ],
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () {
            final auth = ref.read(authProvider);
            PosReceiptDialog.show(context, sale: sale, storeName: auth.currentStore?.name ?? 'Tokona Store', cashierName: auth.currentUser?.fullName, customerPhone: sale.customerPhone, storeAddress: auth.currentStore?.address, storePhone: auth.currentStore?.phone);
          },
          icon: const Icon(Icons.receipt_outlined, size: 16),
          label: const Text('Struk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
      ),
    ]);
  }
}
