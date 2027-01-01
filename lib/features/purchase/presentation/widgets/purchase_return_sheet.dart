import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/proof_photo_picker.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_return_settings_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_return_form_parts.dart';

class PurchaseReturnSheet extends ConsumerStatefulWidget {
  final PurchaseModel purchase;
  const PurchaseReturnSheet({super.key, required this.purchase});

  static Future<bool?> show(BuildContext context, PurchaseModel purchase) => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PurchaseReturnSheet(purchase: purchase),
      );

  @override
  ConsumerState<PurchaseReturnSheet> createState() => _PurchaseReturnSheetState();
}

class _PurchaseReturnSheetState extends ConsumerState<PurchaseReturnSheet> {
  static const _reasons = ['Barang Rusak / Cacat', 'Salah Kirim / Varian', 'Barang Kurang / Kosong', 'Tidak Sesuai Pesanan'];
  PurchaseReturnType _type = PurchaseReturnType.returnGoodsRefund;
  bool _deductStock = true;
  String _reason = _reasons.first;
  String? _proofPath;
  bool _loading = true;
  bool _submitting = false;
  Map<String, double> _maxQtyMap = {};
  final Map<String, double> _selectedQty = {};
  final _refundCtrl = TextEditingController();
  final _trackingCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadReturnable();
  }

  @override
  void dispose() {
    _refundCtrl.dispose();
    _trackingCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadReturnable() async {
    final map = await const PurchaseReturnDao().getReturnableQtyMap(widget.purchase);
    if (!mounted) return;
    setState(() {
      _maxQtyMap = map;
      for (final item in widget.purchase.items) {
        _selectedQty[item.productId] = 0.0;
      }
      _loading = false;
    });
  }

  double get _netFactor => widget.purchase.totalAmount > 0
      ? (widget.purchase.grandTotal / widget.purchase.totalAmount).clamp(0.0, 10.0)
      : 1.0;

  void _recalcSuggestedRefund() {
    double sum = 0.0;
    for (final item in widget.purchase.items) {
      final q = _selectedQty[item.productId] ?? 0.0;
      if (q > 0) sum += q * item.baseUnitCost * _netFactor;
    }
    _refundCtrl.text = sum > 0 ? sum.round().toString() : '';
  }

  Future<void> _submit() async {
    final settings = ref.read(purchaseReturnSettingsProvider);
    final daysSince = DateTime.now().difference(widget.purchase.updatedAt).inDays;
    final totalReturnable = _maxQtyMap.values.fold<double>(0.0, (a, b) => a + b);
    if (daysSince > settings.returnWindowDays) {
      AppToast.showWarning(context, 'Batas retur ${settings.returnWindowDays} hari telah berakhir');
      return;
    }
    if (totalReturnable <= 0) {
      AppToast.showWarning(context, 'Semua barang sudah terjual dan tidak dapat diretur');
      return;
    }

    final chosenItems = <PurchaseReturnItem>[];
    for (final item in widget.purchase.items) {
      final q = _selectedQty[item.productId] ?? 0.0;
      if (q > 0) {
        chosenItems.add(PurchaseReturnItem(
          purchaseItemId: item.id,
          productId: item.productId,
          productName: item.productName ?? 'Produk',
          unitName: 'Pcs',
          qtyBase: q,
          refundAmount: q * item.baseUnitCost * _netFactor,
        ));
      }
    }
    final amount = double.tryParse(_refundCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;
    if (chosenItems.isEmpty && _type == PurchaseReturnType.returnGoodsRefund) {
      AppToast.showWarning(context, 'Pilih minimal 1 barang untuk diretur');
      return;
    }
    if (amount <= 0) {
      AppToast.showWarning(context, 'Masukkan nominal dana retur');
      return;
    }

    setState(() => _submitting = true);
    try {
      final settings = ref.read(purchaseReturnSettingsProvider);
      final deduct = _type == PurchaseReturnType.returnGoodsRefund ? true : _deductStock;
      await const PurchaseReturnDao().createReturn(
        purchase: widget.purchase,
        returnType: _type,
        reason: _reason,
        items: chosenItems,
        refundAmount: amount,
        deductStock: deduct,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        proofImagePath: _proofPath,
        returnTrackingNumber: _type == PurchaseReturnType.returnGoodsRefund ? _trackingCtrl.text.trim() : null,
        returnShipDays: settings.returnShipDays,
      );
      if (!mounted) return;
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) ref.read(productListProvider.notifier).loadProducts(storeId);
      AppToast.showSuccess(context, 'Pengajuan retur tersimpan');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal menyimpan retur: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final settings = ref.watch(purchaseReturnSettingsProvider);
    final daysSince = DateTime.now().difference(widget.purchase.updatedAt).inDays;
    final daysLeft = settings.returnWindowDays - daysSince;
    final isExpired = daysLeft < 0;
    final totalReturnable = _maxQtyMap.values.fold<double>(0.0, (a, b) => a + b);
    final allSold = !_loading && totalReturnable <= 0;
    final canSubmit = !_submitting && !_loading && !isExpired && !allSold;

    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Ajukan Retur & Refund', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text('${widget.purchase.invoiceNumber} • ${widget.purchase.platform ?? "Supplier"}', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                    ]),
                  ),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buildReturnWindowBanner(context, daysLeft, settings.returnWindowDays),
                          if (allSold) buildReturnSoldBanner(context),
                          const SizedBox(height: 12),
                          Text('Tipe Pengembalian', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                          const SizedBox(height: 6),
                          Row(children: [
                            Expanded(child: buildReturnTypeCard(context, type: PurchaseReturnType.returnGoodsRefund, selected: _type, subtitle: 'Kirim balik barang', accent: accent, border: border, onTap: () => setState(() => _type = PurchaseReturnType.returnGoodsRefund))),
                            const SizedBox(width: 8),
                            Expanded(child: buildReturnTypeCard(context, type: PurchaseReturnType.refundOnly, selected: _type, subtitle: 'Tanpa kirim barang', accent: accent, border: border, onTap: () => setState(() => _type = PurchaseReturnType.refundOnly))),
                          ]),
                          const SizedBox(height: 12),
                          if (_type == PurchaseReturnType.refundOnly)
                            buildRefundOnlyStockToggle(context, value: _deductStock, accent: accent, border: border, onChanged: (v) => setState(() => _deductStock = v)),
                          Text('Pilih Barang Bermasalah', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                          const SizedBox(height: 6),
                          ...widget.purchase.items.map((item) {
                            final maxQty = _maxQtyMap[item.productId] ?? 0.0;
                            final cur = _selectedQty[item.productId] ?? 0.0;
                            return buildReturnItemTile(
                              context,
                              item: item, maxQty: maxQty, currentQty: cur, netUnitCost: item.baseUnitCost * _netFactor, border: border, accent: accent,
                              onDecrement: () => setState(() { _selectedQty[item.productId] = (cur - 1).clamp(0.0, maxQty); _recalcSuggestedRefund(); }),
                              onIncrement: () => setState(() { _selectedQty[item.productId] = (cur + 1).clamp(0.0, maxQty); _recalcSuggestedRefund(); }),
                            );
                          }),
                          const SizedBox(height: 10),
                          Text('Alasan Retur', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _reasons.map((r) {
                              final active = _reason == r;
                              return ChoiceChip(
                                label: Text(r, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: active ? Colors.white : context.textMain)),
                                selected: active,
                                selectedColor: accent,
                                backgroundColor: context.subtleBg,
                                side: BorderSide(color: active ? accent : border),
                                onSelected: (_) => setState(() => _reason = r),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _refundCtrl,
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: context.textMain, fontWeight: FontWeight.w700),
                            decoration: InputDecoration(labelText: 'Nominal Dana Kembali (Rp)', prefixText: 'Rp ', filled: true, fillColor: context.subtleBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border))),
                          ),
                          if (_type == PurchaseReturnType.returnGoodsRefund) ...[
                            const SizedBox(height: 10),
                            TextField(
                              controller: _trackingCtrl,
                              style: TextStyle(color: context.textMain),
                              decoration: InputDecoration(labelText: 'Resi Kirim Balik (Opsional)', hintText: 'Bisa diisi nanti di Monitor Retur', filled: true, fillColor: context.subtleBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border))),
                            ),
                          ],
                          const SizedBox(height: 10),
                          TextField(
                            controller: _notesCtrl,
                            style: TextStyle(color: context.textMain, fontSize: 12.5),
                            decoration: InputDecoration(
                              labelText: 'Catatan (Opsional)',
                              filled: true,
                              fillColor: context.subtleBg,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ProofPhotoPicker(
                            imagePath: _proofPath,
                            label: 'Bukti Foto Retur / Unboxing',
                            hint: 'Kamera / Galeri (opsional)',
                            onImagePicked: (p) => setState(() => _proofPath = p),
                          ),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: ElevatedButton(
                onPressed: canSubmit ? _submit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _submitting ? 'Menyimpan...' : (isExpired || allSold) ? 'Retur Tidak Tersedia' : 'Ajukan Retur & Refund',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
