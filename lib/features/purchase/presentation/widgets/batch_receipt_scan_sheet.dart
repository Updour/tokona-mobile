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
import 'package:tokona/features/purchase/presentation/widgets/batch_receipt_thumb_strip.dart';

class _BatchDraft {
  final String path;
  final MarketplaceReceiptOcrResult? ocr;
  final CreatePurchaseItemDto? matchedItem;
  final bool isDuplicate;
  final String? error;
  double qty;
  double subtotal;
  String? selectedProductId;
  bool saved = false, skipped = false;

  _BatchDraft({required this.path, this.ocr, this.matchedItem, this.isDuplicate = false, this.error, this.qty = 1, this.subtotal = 0, this.selectedProductId});
}

class BatchReceiptScanSheet extends ConsumerStatefulWidget {
  const BatchReceiptScanSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const BatchReceiptScanSheet(),
      );

  @override
  ConsumerState<BatchReceiptScanSheet> createState() => _BatchReceiptScanSheetState();
}

class _BatchReceiptScanSheetState extends ConsumerState<BatchReceiptScanSheet> {
  final List<_BatchDraft> _drafts = [];
  final _qtyCtrl = TextEditingController();
  final _subtotalCtrl = TextEditingController();
  bool _scanning = false, _saving = false;
  int _scanDone = 0, _scanTotal = 0, _currentIndex = 0;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _subtotalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndScanMultiple({bool append = false}) async {
    final files = await ImagePicker().pickMultiImage(maxWidth: 1000, imageQuality: 75);
    if (files.isEmpty || !mounted) return;
    if (append) _saveControllersToDraft();

    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) {
      await ref.read(productListProvider.notifier).loadProducts(storeId);
      await ref.read(purchaseControllerProvider.notifier).loadPurchases(storeId);
    }
    if (!mounted) return;

    final products = ref.read(productListProvider).products;
    final existing = ref.read(purchaseControllerProvider).purchases;
    final apiKey = await MarketplaceReceiptOcrService.getApiKey();
    final startIndex = append ? _drafts.length : 0;

    setState(() {
      if (!append) { _drafts.clear(); _currentIndex = 0; }
      _scanning = true; _scanDone = 0; _scanTotal = files.length;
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
          final dup = existing.any((p) => (inv.isNotEmpty && p.invoiceNumber.trim().toLowerCase() == inv) || (resi.isNotEmpty && (p.trackingNumber ?? '').trim().toLowerCase() == resi));
          final qty = (ocr.itemQty ?? 0) > 0 ? ocr.itemQty! : 1.0;
          _drafts.add(_BatchDraft(path: file.path, ocr: ocr, matchedItem: item, isDuplicate: dup, qty: qty, subtotal: effSub, selectedProductId: item?.productId));
        }
      } catch (e) {
        _drafts.add(_BatchDraft(path: file.path, error: 'Gagal scan: $e'));
      }
      if (mounted) setState(() => _scanDone++);
    }

    if (!mounted) return;
    setState(() { _scanning = false; if (append && startIndex < _drafts.length) _currentIndex = startIndex; _syncControllers(); });
  }

  double _effectiveSubtotal(MarketplaceReceiptOcrResult ocr) {
    final fee = ocr.serviceFee ?? 0, ship = ocr.shippingFee ?? 0, shipDisc = ocr.shippingDiscount ?? 0, voucher = ocr.voucherDiscount ?? 0;
    final sub = (ocr.productSubtotal ?? 0) > 0 ? ocr.productSubtotal! : ((ocr.totalOrder ?? 0) > 0 ? (ocr.totalOrder! - ship + shipDisc + voucher - fee).clamp(0.0, double.infinity) : 0.0);
    return sub > 0 ? sub : (ocr.totalOrder ?? 0);
  }

  void _saveControllersToDraft() {
    if (_drafts.isEmpty || _currentIndex >= _drafts.length) return;
    final d = _drafts[_currentIndex];
    d.qty = (CurrencyFormatter.parse(_qtyCtrl.text) > 0) ? CurrencyFormatter.parse(_qtyCtrl.text) : 1.0;
    d.subtotal = CurrencyFormatter.parse(_subtotalCtrl.text);
  }

  void _syncControllers() {
    if (_drafts.isEmpty || _currentIndex >= _drafts.length) return;
    final d = _drafts[_currentIndex];
    _qtyCtrl.text = d.qty % 1 == 0 ? d.qty.toInt().toString() : d.qty.toString();
    _subtotalCtrl.text = d.subtotal > 0 ? CurrencyFormatter.formatNumber(d.subtotal) : '';
  }

  void _jumpTo(int idx) {
    if (idx < 0 || idx >= _drafts.length) return;
    _saveControllersToDraft();
    setState(() { _currentIndex = idx; _syncControllers(); });
  }

  void _advanceNext() {
    for (var i = _currentIndex + 1; i < _drafts.length; i++) {
      if (!_drafts[i].saved && !_drafts[i].skipped) return _jumpTo(i);
    }
    for (var i = 0; i < _currentIndex; i++) {
      if (!_drafts[i].saved && !_drafts[i].skipped) return _jumpTo(i);
    }
    final savedCount = _drafts.where((d) => d.saved).length;
    AppToast.showSuccess(context, 'Selesai! $savedCount tersimpan dari ${_drafts.length} foto.');
    Navigator.of(context).pop();
  }

  Future<void> _saveCurrent() async {
    _saveControllersToDraft();
    final draft = _drafts[_currentIndex];
    final ocr = draft.ocr;
    if (ocr == null) return _advanceNext();

    final auth = ref.read(authProvider);
    final store = auth.currentStore, user = auth.currentUser;
    if (store == null || user == null) return;

    final product = ref.read(productListProvider).products.where((p) => p.id == draft.selectedProductId).firstOrNull;
    if (product == null) {
      AppToast.showWarning(context, 'Pilih produk toko yang sesuai terlebih dahulu');
      return;
    }

    setState(() => _saving = true);
    try {
      final qty = draft.qty > 0 ? draft.qty : 1.0;
      final sameAsMatched = draft.matchedItem?.productId == product.id;
      final unitId = sameAsMatched ? draft.matchedItem?.unitId : null;
      final unitName = sameAsMatched ? (draft.matchedItem?.unitName ?? product.baseUnit) : product.baseUnit;
      final factor = sameAsMatched ? (draft.matchedItem?.conversionFactor ?? 1.0) : 1.0;
      final unitCost = (draft.subtotal / qty).roundToDouble();
      final payAccount = await AddPurchasePayloadBuilder.resolveScannedPaymentAccount(ref, store.id, ocr.paymentMethod);

      final dto = CreatePurchaseDto(
        storeId: store.id, userId: user.id, invoiceNumber: ocr.orderNumber?.trim().isNotEmpty == true ? ocr.orderNumber!.trim() : null,
        supplierName: ocr.storeName?.trim().isNotEmpty == true ? ocr.storeName!.trim() : 'Shopee',
        purchaseType: 'online', platform: 'Shopee', paymentAccount: payAccount,
        serviceFee: ocr.serviceFee ?? 0, shippingFee: ocr.shippingFee ?? 0, shippingDiscount: ocr.shippingDiscount ?? 0, voucherDiscount: ocr.voucherDiscount ?? 0,
        status: (ocr.trackingNumber != null && ocr.trackingNumber!.isNotEmpty) ? 'shipping' : 'pre_order',
        trackingNumber: ocr.trackingNumber, estimatedArrival: ocr.estimatedArrival, estimatedArrivalEnd: ocr.estimatedArrival,
        imagePath: draft.path, addToStock: true, updateHpp: true,
        items: [CreatePurchaseItemDto(productId: product.id, productName: product.name, unitId: unitId, unitName: unitName, quantity: qty, conversionFactor: factor, unitCost: unitCost)],
      );

      final ok = await ref.read(purchaseControllerProvider.notifier).recordPurchase(dto);
      if (!mounted) return;
      if (ok != null) {
        draft.saved = true;
        await ref.read(activeOrdersProvider.notifier).loadOrders(store.id);
        await ref.read(purchaseControllerProvider.notifier).loadPurchases(store.id);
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
    final isDark = context.isDark, border = isDark ? const Color(0xFF334155) : AppColors.border;
    final products = ref.watch(productListProvider).products, savedCount = _drafts.where((d) => d.saved).length;
    final mq = MediaQuery.of(context), bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.92),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Scan Banyak Struk', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                Text(_drafts.isEmpty ? 'Pilih beberapa screenshot sekaligus di galeri' : 'Foto ${_currentIndex + 1}/${_drafts.length} • Tersimpan: $savedCount', style: TextStyle(fontSize: 11, color: context.textSub)),
              ])),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            if (_drafts.isNotEmpty && !_scanning) ...[
              const SizedBox(height: 8),
              BatchReceiptThumbStrip(items: _drafts.map((d) => BatchReceiptThumbItem(path: d.path, saved: d.saved, skipped: d.skipped)).toList(), currentIndex: _currentIndex, onSelect: _jumpTo, onAddMore: _saving ? null : () => _pickAndScanMultiple(append: true)),
            ],
            const SizedBox(height: 10),
            if (_scanning)
              Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const CircularProgressIndicator(color: AppColors.primary), const SizedBox(height: 12), Text('Memindai struk $_scanDone / $_scanTotal...', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textMain))])))
            else if (_drafts.isEmpty)
              Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                ElevatedButton.icon(onPressed: _pickAndScanMultiple, icon: const Icon(Icons.photo_library_rounded, color: Colors.white), label: const Text('Pilih Banyak Screenshot', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
                const SizedBox(height: 10),
                Text('Android 12 ke bawah: tekan tahan foto pertama untuk centang beberapa foto.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: context.textSub)),
              ])))
            else
              Expanded(child: _buildReviewBody(_drafts[_currentIndex], products, border, isDark)),
          ]),
        ),
      ),
    );
  }

  Widget _buildReviewBody(_BatchDraft d, List<ProductModel> products, Color border, bool isDark) {
    final ocr = d.ocr;
    final parsedQty = CurrencyFormatter.parse(_qtyCtrl.text) > 0 ? CurrencyFormatter.parse(_qtyCtrl.text) : 1.0;
    final parsedSub = CurrencyFormatter.parse(_subtotalCtrl.text);
    final unitHpp = parsedQty > 0 ? parsedSub / parsedQty : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(d.path), height: 140, width: double.infinity, cacheWidth: 480, gaplessPlayback: true, fit: BoxFit.cover)),
          const SizedBox(height: 10),
          if (d.isDuplicate) Container(padding: const EdgeInsets.all(8), margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.22 : 0.14), borderRadius: BorderRadius.circular(10)), child: Text('No. Pesanan / Resi ini sudah pernah tercatat.', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E)))),
          if (d.error != null) Text(d.error!, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
          if (ocr != null) ...[
            _infoRow('No. Pesanan', ocr.orderNumber ?? '-'),
            _infoRow('Resi', ocr.trackingNumber ?? 'Belum ada'),
            _infoRow('Toko', ocr.storeName ?? '-'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: d.selectedProductId,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Cocokkan Produk Toko', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: products.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() => d.selectedProductId = v),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: _qtyCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: 'Qty', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: TextField(controller: _subtotalCtrl, keyboardType: TextInputType.number, inputFormatters: [CurrencyTextInputFormatter()], onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: 'Subtotal Produk (Rp)', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
            ]),
            const SizedBox(height: 6),
            Text('Estimasi HPP/unit: ${CurrencyFormatter.format(unitHpp)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        if (_drafts.length > 1) ...[
          IconButton.outlined(onPressed: _saving || _currentIndex == 0 ? null : () => _jumpTo(_currentIndex - 1), icon: const Icon(Icons.chevron_left_rounded)),
          const SizedBox(width: 6),
        ],
        Expanded(child: OutlinedButton(onPressed: _saving ? null : () { d.skipped = true; _advanceNext(); }, style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: BorderSide(color: border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Lewati', style: TextStyle(fontWeight: FontWeight.w700, color: context.textMain)))),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: ElevatedButton(onPressed: (_saving || ocr == null || d.saved) ? null : _saveCurrent, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(d.saved ? 'Sudah Disimpan' : (_saving ? 'Menyimpan...' : 'Simpan & Lanjut'), style: const TextStyle(fontWeight: FontWeight.w800)))),
      ]),
    ]);
  }

  Widget _infoRow(String label, String val) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: TextStyle(fontSize: 12, color: context.textSub)), Flexible(child: Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), overflow: TextOverflow.ellipsis))]));
}
