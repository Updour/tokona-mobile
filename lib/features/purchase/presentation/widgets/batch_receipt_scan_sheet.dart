import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/services/marketplace_receipt_ocr_service.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_dto.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_item_dto.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/add_purchase_payload_builder.dart';

class _BatchDraft {
  final String path;
  final MarketplaceReceiptOcrResult? ocr;
  final CreatePurchaseItemDto? matchedItem;
  final bool isDuplicate;
  final String? error;
  bool saved = false, skipped = false;
  _BatchDraft({required this.path, this.ocr, this.matchedItem, this.isDuplicate = false, this.error});
}

class BatchReceiptScanSheet extends ConsumerStatefulWidget {
  const BatchReceiptScanSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BatchReceiptScanSheet(),
    );
  }

  @override
  ConsumerState<BatchReceiptScanSheet> createState() => _BatchReceiptScanSheetState();
}

class _BatchReceiptScanSheetState extends ConsumerState<BatchReceiptScanSheet> {
  final List<_BatchDraft> _drafts = [];
  bool _scanning = false;
  bool _saving = false;
  int _scanDone = 0;
  int _scanTotal = 0;
  int _currentIndex = 0;
  String? _selectedProductId;

  Future<void> _pickAndScanMultiple() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(maxWidth: 1000, imageQuality: 75);
    if (files.isEmpty || !mounted) return;

    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) {
      await ref.read(productListProvider.notifier).loadProducts(storeId);
      await ref.read(purchaseControllerProvider.notifier).loadPurchases(storeId);
    }
    if (!mounted) return;

    final products = ref.read(productListProvider).products;
    final existing = ref.read(purchaseControllerProvider).purchases;
    final apiKey = await MarketplaceReceiptOcrService.getApiKey();

    setState(() {
      _drafts.clear();
      _scanning = true;
      _scanDone = 0;
      _scanTotal = files.length;
      _currentIndex = 0;
      _selectedProductId = null;
    });

    for (final file in files) {
      if (!mounted) return;
      try {
        final ocr = await MarketplaceReceiptOcrService.scanFilePath(file.path, apiKey: apiKey);
        if (ocr == null) {
          _drafts.add(_BatchDraft(path: file.path, error: 'Teks tidak terbaca'));
        } else {
          final effSub = _effectiveSubtotal(ocr);
          final item = AddPurchasePayloadBuilder.tryMatchScannedItem(products, ocr, overrideSubtotal: effSub);
          final inv = ocr.orderNumber?.trim().toLowerCase() ?? '';
          final resi = ocr.trackingNumber?.trim().toLowerCase() ?? '';
          final dup = existing.any((p) =>
              (inv.isNotEmpty && p.invoiceNumber.trim().toLowerCase() == inv) ||
              (resi.isNotEmpty && (p.trackingNumber ?? '').trim().toLowerCase() == resi));
          _drafts.add(_BatchDraft(path: file.path, ocr: ocr, matchedItem: item, isDuplicate: dup));
        }
      } catch (e) {
        _drafts.add(_BatchDraft(path: file.path, error: 'Gagal scan: $e'));
      }
      if (mounted) setState(() => _scanDone++);
    }

    if (!mounted) return;
    setState(() {
      _scanning = false;
      _syncSelectedProduct();
    });
  }

  double _effectiveSubtotal(MarketplaceReceiptOcrResult ocr) {
    final fee = ocr.serviceFee ?? 0;
    final ship = ocr.shippingFee ?? 0;
    final shipDisc = ocr.shippingDiscount ?? 0;
    final voucher = ocr.voucherDiscount ?? 0;
    final sub = (ocr.productSubtotal ?? 0) > 0
        ? ocr.productSubtotal!
        : ((ocr.totalOrder ?? 0) > 0 ? (ocr.totalOrder! - ship + shipDisc + voucher - fee).clamp(0.0, double.infinity) : 0.0);
    return sub > 0 ? sub : (ocr.totalOrder ?? 0);
  }

  void _syncSelectedProduct() {
    if (_currentIndex >= 0 && _currentIndex < _drafts.length) {
      _selectedProductId = _drafts[_currentIndex].matchedItem?.productId;
    }
  }

  void _advanceNext() {
    for (var i = _currentIndex + 1; i < _drafts.length; i++) {
      if (!_drafts[i].saved && !_drafts[i].skipped) {
        setState(() {
          _currentIndex = i;
          _syncSelectedProduct();
        });
        return;
      }
    }
    final remaining = _drafts.where((d) => !d.saved && !d.skipped).length;
    if (remaining == 0) {
      final savedCount = _drafts.where((d) => d.saved).length;
      AppToast.showSuccess(context, 'Selesai! $savedCount pesanan disimpan dari ${_drafts.length} foto.');
      Navigator.of(context).pop();
    } else {
      setState(() {});
    }
  }

  Future<void> _saveCurrent() async {
    final draft = _drafts[_currentIndex];
    final ocr = draft.ocr;
    if (ocr == null) return _advanceNext();

    final auth = ref.read(authProvider);
    final store = auth.currentStore;
    final user = auth.currentUser;
    if (store == null || user == null) return;

    final products = ref.read(productListProvider).products;
    ProductModel? product;
    if (_selectedProductId != null) {
      product = products.where((p) => p.id == _selectedProductId).firstOrNull;
    }
    if (product == null) {
      AppToast.showWarning(context, 'Pilih produk toko yang sesuai terlebih dahulu');
      return;
    }

    setState(() => _saving = true);
    try {
      final effSub = _effectiveSubtotal(ocr);
      final fee = ocr.serviceFee ?? 0, ship = ocr.shippingFee ?? 0, shipDisc = ocr.shippingDiscount ?? 0, voucher = ocr.voucherDiscount ?? 0;
      final qty = (ocr.itemQty ?? 0) > 0 ? ocr.itemQty! : 1.0;
      final unitName = draft.matchedItem?.unitName ?? product.baseUnit;
      final factor = draft.matchedItem?.conversionFactor ?? 1.0;
      final unitCost = (effSub / qty).roundToDouble();
      final payAccount = await AddPurchasePayloadBuilder.resolveScannedPaymentAccount(ref, store.id, ocr.paymentMethod);

    final dto = CreatePurchaseDto(
        storeId: store.id, userId: user.id, invoiceNumber: ocr.orderNumber?.trim().isNotEmpty == true ? ocr.orderNumber!.trim() : null,
        supplierName: ocr.storeName?.trim().isNotEmpty == true ? ocr.storeName!.trim() : 'Shopee',
        purchaseType: 'online', platform: 'Shopee', paymentAccount: payAccount,
        serviceFee: fee, shippingFee: ship, shippingDiscount: shipDisc, voucherDiscount: voucher,
        status: (ocr.trackingNumber != null && ocr.trackingNumber!.isNotEmpty) ? 'shipping' : 'pre_order',
        trackingNumber: ocr.trackingNumber, estimatedArrival: ocr.estimatedArrival, estimatedArrivalEnd: ocr.estimatedArrival,
        imagePath: draft.path, addToStock: true, updateHpp: true,
        items: [CreatePurchaseItemDto(productId: product.id, productName: product.name, unitId: draft.matchedItem?.unitId, unitName: unitName, quantity: qty, conversionFactor: factor, unitCost: unitCost)],
      );

      final ok = await ref.read(purchaseControllerProvider.notifier).recordPurchase(dto);
      if (!mounted) return;
      if (ok != null) {
        draft.saved = true;
        await ref.read(activeOrdersProvider.notifier).loadOrders(store.id);
        if (!mounted) return;
        AppToast.showSuccess(context, 'Tersimpan: ${product.name} (${qty.toStringAsFixed(0)} $unitName)');
        _advanceNext();
      } else {
        AppToast.showError(context, 'Gagal menyimpan pesanan');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;
    final products = ref.watch(productListProvider).products;
    final savedCount = _drafts.where((d) => d.saved).length;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Scan Banyak Struk (Batch)', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                Text(_drafts.isEmpty ? 'Pilih banyak screenshot sekali upload, cek lalu lanjut otomatis' : 'Review ${_currentIndex + 1}/${_drafts.length} • Tersimpan: $savedCount', style: TextStyle(fontSize: 11, color: context.textSub)),
              ])),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 12),
            if (_scanning)
              Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 12),
                Text('Memindai struk $_scanDone / $_scanTotal...', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textMain)),
              ])))
            else if (_drafts.isEmpty)
              Expanded(child: Center(child: ElevatedButton.icon(
                onPressed: _pickAndScanMultiple,
                icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
                label: const Text('Pilih Banyak Screenshot Struk', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              )))
            else
              Expanded(child: _buildReviewBody(_drafts[_currentIndex], products, borderColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewBody(_BatchDraft d, List<ProductModel> products, Color borderColor) {
    final ocr = d.ocr;
    final total = (ocr?.totalOrder ?? 0) > 0 ? ocr!.totalOrder! : (ocr?.productSubtotal ?? 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(d.path), height: 150, width: double.infinity, cacheWidth: 480, fit: BoxFit.cover)),
          const SizedBox(height: 10),
          if (d.isDuplicate) Container(padding: const EdgeInsets.all(8), margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)), child: const Text('Perhatian: No. Pesanan / Resi ini sudah pernah tercatat sebelumnya.', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E)))),
          if (d.error != null) Text(d.error!, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
          if (ocr != null) ...[
            _infoRow('No. Pesanan', ocr.orderNumber ?? '-'),
            _infoRow('Resi', ocr.trackingNumber ?? 'Belum ada'),
            _infoRow('Toko', ocr.storeName ?? '-'),
            _infoRow('Qty terbaca', '${(ocr.itemQty ?? 1).toStringAsFixed(0)} ${ocr.itemUnit ?? 'Pcs'}'),
            _infoRow('Total Pesanan', CurrencyFormatter.format(total)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _selectedProductId,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Cocokkan Produk Toko', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: products.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() => _selectedProductId = v),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: _saving ? null : () { d.skipped = true; _advanceNext(); }, style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13), side: BorderSide(color: borderColor), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Lewati', style: TextStyle(fontWeight: FontWeight.w700, color: context.textMain)))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: ElevatedButton(onPressed: (_saving || ocr == null) ? null : _saveCurrent, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(_saving ? 'Menyimpan...' : 'Simpan & Lanjut', style: const TextStyle(fontWeight: FontWeight.w800)))),
      ]),
    ]);
  }

  Widget _infoRow(String label, String val) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(fontSize: 12, color: context.textSub)),
          Flexible(child: Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), overflow: TextOverflow.ellipsis)),
        ]),
      );
}
