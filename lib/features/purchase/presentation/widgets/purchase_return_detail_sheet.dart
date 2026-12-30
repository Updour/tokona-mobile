import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/proof_photo_picker.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class PurchaseReturnDetailSheet extends ConsumerWidget {
  final PurchaseReturnModel item;
  const PurchaseReturnDetailSheet({super.key, required this.item});

  static Future<bool?> show(BuildContext context, PurchaseReturnModel item) => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PurchaseReturnDetailSheet(item: item),
      );

  Future<void> _inputTracking(BuildContext context) async {
    final ctrl = TextEditingController(text: item.returnTrackingNumber ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resi Kirim Balik'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Masukkan nomor resi retur')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null && res.isNotEmpty && context.mounted) {
      await const PurchaseReturnDao().updateReturnTracking(item.id, res);
      if (context.mounted) {
        AppToast.showSuccess(context, 'Resi kirim balik disimpan');
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _onProofChanged(BuildContext context, String? path) async {
    if (path == null || path.isEmpty || !context.mounted) return;
    await const PurchaseReturnDao().updateProofImage(item.id, path);
    if (context.mounted) {
      AppToast.showSuccess(context, 'Bukti foto retur disimpan');
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _approve(BuildContext context) async {
    await const PurchaseReturnDao().approveReturn(item.id);
    if (context.mounted) {
      AppToast.showSuccess(context, 'Status retur: Disetujui');
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final ok = await AppDialog.showConfirmation(
      context,
      title: 'Tandai Retur Ditolak?',
      message: item.deductStock
          ? 'Stok barang dari retur ${item.invoiceNumber} akan dikembalikan ke stok toko & tercatat di mutasi stok.'
          : 'Pengajuan retur ${item.invoiceNumber} akan ditandai ditolak.',
      confirmText: 'Ya, Ditolak',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );
    if (ok != true || !context.mounted) return;
    await const PurchaseReturnDao().rejectReturn(item.id);
    if (!context.mounted) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) ref.read(productListProvider.notifier).loadProducts(storeId);
    AppToast.showSuccess(context, item.deductStock ? 'Retur ditolak & stok dikembalikan' : 'Retur ditolak');
    Navigator.of(context).pop(true);
  }

  Future<void> _markRefunded(BuildContext context, WidgetRef ref) async {
    await const PurchaseReturnDao().markRefunded(item.id);
    if (!context.mounted) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) {
      await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
      if (!context.mounted) return;
      ref.read(reportControllerProvider.notifier).loadReport(storeId);
    }
    AppToast.showSuccess(context, 'Dana retur masuk & saldo rekening bertambah');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final fmt = DateFormat('dd MMM yyyy, HH:mm');
    final stockEffect = item.isRejected
        ? (item.deductStock ? 'Stok dikembalikan ke batch & tercatat di mutasi stok (Masuk)' : 'Tidak ada perubahan stok')
        : (item.deductStock
            ? 'Stok dikurangi dari batch pembelian & tercatat di mutasi stok (Keluar)'
            : 'Stok tetap (HPP batch disesuaikan senilai refund)');

    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Detail Retur & Refund', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('${item.invoiceNumber} • ${item.returnType.label}', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                ]),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
            ]),
            Expanded(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                    child: Column(children: [
                      _row(context, 'Status', '${item.status.label}${item.autoRefunded ? " (Auto-Cair)" : ""}'),
                      _row(context, 'Dana Retur', CurrencyFormatter.format(item.refundAmount)),
                      _row(context, 'Alasan', item.reason),
                      _row(context, 'Diajukan', fmt.format(item.createdAt)),
                      if (item.refundedAt != null) _row(context, 'Dana Masuk', fmt.format(item.refundedAt!)),
                      if (item.returnTrackingNumber != null && item.returnTrackingNumber!.isNotEmpty)
                        _row(context, 'Resi Balik', item.returnTrackingNumber!, copyable: true),
                      if (item.notes != null && item.notes!.isNotEmpty) _row(context, 'Catatan', item.notes!),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Pencatatan Stok & HPP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
                      const SizedBox(height: 4),
                      Text(stockEffect, style: TextStyle(fontSize: 11.5, color: context.textSub)),
                      if (item.items.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ...item.items.map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                Expanded(child: Text('${e.productName} (${e.qtyBase.toStringAsFixed(0)} ${e.unitName})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain))),
                                Text(CurrencyFormatter.format(e.refundAmount), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textSub)),
                              ]),
                            )),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 10),
                  ProofPhotoPicker(
                    imagePath: item.proofImagePath,
                    label: 'Bukti Foto Retur',
                    hint: 'Kamera / Galeri (opsional)',
                    onImagePicked: (p) => _onProofChanged(context, p),
                  ),
                ]),
              ),
            ),
            if (item.isPending) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (item.status == PurchaseReturnStatus.requested)
                  OutlinedButton(onPressed: () => _approve(context), child: const Text('Disetujui')),
                if (item.isGoodsReturn)
                  OutlinedButton(onPressed: () => _inputTracking(context), child: Text(item.returnTrackingNumber == null ? 'Isi Resi Balik' : 'Ubah Resi')),
                OutlinedButton(
                  onPressed: () => _reject(context, ref),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                  child: const Text('Ditolak'),
                ),
                ElevatedButton(
                  onPressed: () => _markRefunded(context, ref),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  child: const Text('Tandai Dana Masuk'),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String val, {bool copyable = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3.5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: context.textSub)),
          const SizedBox(width: 8),
          Flexible(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), textAlign: TextAlign.end)),
              if (copyable) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () { Clipboard.setData(ClipboardData(text: val)); AppToast.showSuccess(context, '$label disalin'); },
                  child: Icon(Icons.copy_rounded, size: 13, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                ),
              ],
            ]),
          ),
        ]),
      );
}
