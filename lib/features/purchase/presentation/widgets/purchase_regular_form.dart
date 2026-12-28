import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/product/domain/models/product_model.dart'; import 'package:tokona/features/purchase/data/services/marketplace_receipt_ocr_service.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_item_dto.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_ai_autofill_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_device_chips.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_estimate_range_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_installment_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_item_list_section.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_marketplace_breakdown_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_online_mode_switch.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_optional_section.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_payment_account_chips.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_product_selector.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_status_selector.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_summary_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_supplier_field.dart';
import 'package:tokona/features/supplier/domain/models/supplier_model.dart';

class PurchaseRegularForm extends StatefulWidget {
  final TextEditingController supplierController;
  final String purchaseType;
  final ValueChanged<SupplierModel> onSupplierSelected;
  final TextEditingController invoiceController;
  final TextEditingController trackingController;
  final String deviceTag;
  final ValueChanged<String> onDeviceSelected;
  final String paymentAccount;
  final ValueChanged<String> onAccountSelected;
  final int installmentMonths;
  final TextEditingController installmentController;
  final ValueChanged<int> onTenorChanged;
  final VoidCallback onInstallmentChanged;
  final String status;
  final int poDays;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<int> onPoDaysChanged;
  final DateTime? estArrivalStart;
  final DateTime? estArrivalEnd;
  final ValueChanged<DateTimeRange?> onRangeChanged;
  final List<ProductModel> products;
  final List<CreatePurchaseItemDto> items;
  final ValueChanged<CreatePurchaseItemDto> onAddItem;
  final void Function(int index, CreatePurchaseItemDto updated) onEditItem;
  final ValueChanged<int> onRemoveItem;
  final TextEditingController serviceFeeController;
  final TextEditingController shippingFeeController;
  final TextEditingController shippingDiscountController;
  final TextEditingController voucherDiscountController;
  final VoidCallback onMarketplaceFeesChanged;
  final double itemsTotal;
  final double serviceFee;
  final double shippingFee;
  final double shippingDiscount;
  final double voucherDiscount;
  final double scannedProductSubtotal;
  final ValueChanged<MarketplaceReceiptOcrResult>? onReceiptScanned;
  final ValueChanged<bool>? onScanningChanged;
  final bool updateHpp;
  final ValueChanged<bool>? onUpdateHppChanged;
  final TextEditingController notesController;
  final String? proofImagePath;
  final ValueChanged<String?> onImagePicked;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback onSubmit;

  const PurchaseRegularForm({
    super.key,
    required this.supplierController,
    required this.purchaseType,
    required this.onSupplierSelected,
    required this.invoiceController,
    required this.trackingController,
    required this.deviceTag,
    required this.onDeviceSelected,
    required this.paymentAccount,
    required this.onAccountSelected,
    required this.installmentMonths,
    required this.installmentController,
    required this.onTenorChanged,
    required this.onInstallmentChanged,
    required this.status,
    required this.poDays,
    required this.onStatusChanged,
    required this.onPoDaysChanged,
    required this.estArrivalStart,
    required this.estArrivalEnd,
    required this.onRangeChanged,
    required this.products,
    required this.items,
    required this.onAddItem,
    required this.onEditItem,
    required this.onRemoveItem,
    required this.serviceFeeController,
    required this.shippingFeeController,
    required this.shippingDiscountController,
    required this.voucherDiscountController,
    required this.onMarketplaceFeesChanged,
    required this.itemsTotal,
    required this.serviceFee,
    required this.shippingFee,
    required this.shippingDiscount,
    required this.voucherDiscount,
    this.scannedProductSubtotal = 0.0,
    this.onReceiptScanned,
    this.onScanningChanged,
    this.updateHpp = false,
    this.onUpdateHppChanged,
    required this.notesController,
    required this.proofImagePath,
    required this.onImagePicked,
    required this.isSubmitting,
    required this.errorMessage,
    required this.onSubmit,
  });

  @override
  State<PurchaseRegularForm> createState() => _PurchaseRegularFormState();
}

class _PurchaseRegularFormState extends State<PurchaseRegularForm> {
  bool _isAiMode = true;

  @override
  Widget build(BuildContext context) {
    final isOnline = widget.purchaseType == 'online';
    final isPaylater = widget.paymentAccount.toLowerCase().contains('paylater') ||
        widget.paymentAccount.toLowerCase().contains('spaylater') ||
        widget.installmentMonths > 1;
    final showManualFields = !isOnline || !_isAiMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildModernCard(
          context,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionLabel('SUMBER & PEMBAYARAN'),
                if (isOnline) PurchaseOnlineModeSwitch(isAiMode: _isAiMode, onChanged: (v) => setState(() => _isAiMode = v)),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: isOnline && _isAiMode
                  ? PurchaseAiAutofillCard(serviceFeeController: widget.serviceFeeController, shippingFeeController: widget.shippingFeeController, shippingDiscountController: widget.shippingDiscountController, voucherDiscountController: widget.voucherDiscountController, invoiceController: widget.invoiceController, onReceiptScanned: (r) { widget.onReceiptScanned?.call(r); setState(() => _isAiMode = false); }, onScanningChanged: widget.onScanningChanged, onChanged: widget.onMarketplaceFeesChanged)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PurchaseSupplierField(controller: widget.supplierController, purchaseType: widget.purchaseType, onSupplierSelected: widget.onSupplierSelected),
                        if (isOnline) ...[const SizedBox(height: 10), PurchaseDeviceChips(selectedDevice: widget.deviceTag, onDeviceSelected: widget.onDeviceSelected)],
                        const SizedBox(height: 10),
                        PurchasePaymentAccountChips(selectedAccount: widget.paymentAccount, onAccountSelected: widget.onAccountSelected),
                        if (isPaylater) ...[
                          const SizedBox(height: 8),
                          PurchaseInstallmentCard(selectedTenor: widget.installmentMonths, installmentController: widget.installmentController, itemsTotal: widget.itemsTotal + widget.serviceFee + widget.shippingFee - widget.shippingDiscount - widget.voucherDiscount, onTenorChanged: widget.onTenorChanged, onChanged: widget.onInstallmentChanged),
                        ],
                      ],
                    ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: showManualFields
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    _buildModernCard(
                      context,
                      children: [
                        _buildSectionLabel('STATUS PENGIRIMAN'),
                        const SizedBox(height: 8),
                        PurchaseStatusSelector(status: widget.status, poDays: widget.poDays, onStatusChanged: widget.onStatusChanged, onPoDaysChanged: widget.onPoDaysChanged),
                        if (widget.status == 'shipping') ...[
                          const SizedBox(height: 10),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: widget.trackingController,
                            builder: (context, val, _) {
                              final courier = _detectCourier(val.text);
                              return TextField(
                                controller: widget.trackingController,
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                decoration: InputDecoration(
                                  labelText: 'No. Resi Pengiriman (Opsional)', hintText: 'Contoh: SPXID048291 / JT12345',
                                  prefixIcon: const Icon(Icons.local_shipping_outlined, size: 18), isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  suffixIcon: courier != null ? Container(margin: const EdgeInsets.only(right: 6, top: 6, bottom: 6), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)), child: Text(courier, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary))) : null,
                                ),
                              );
                            },
                          ),
                        ],
                        if (widget.status != 'received') ...[
                          const SizedBox(height: 10),
                          PurchaseEstimateRangeCard(startDate: widget.estArrivalStart ?? DateTime.now().add(Duration(days: widget.status == 'pre_order' ? widget.poDays : 2)), endDate: widget.estArrivalEnd ?? DateTime.now().add(Duration(days: widget.status == 'pre_order' ? widget.poDays + 3 : 4)), onRangeChanged: widget.onRangeChanged),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    PurchaseProductSelector(products: widget.products, onAddItem: widget.onAddItem, scannedProductSubtotal: widget.scannedProductSubtotal, hasItems: widget.items.isNotEmpty, footer: PurchaseItemListSection(items: widget.items, onEditItem: widget.onEditItem, onRemoveItem: widget.onRemoveItem)),
                    if (isOnline) ...[
                      const SizedBox(height: 10),
                      PurchaseMarketplaceBreakdownCard(serviceFeeController: widget.serviceFeeController, shippingFeeController: widget.shippingFeeController, shippingDiscountController: widget.shippingDiscountController, voucherDiscountController: widget.voucherDiscountController, onChanged: widget.onMarketplaceFeesChanged),
                    ],
                  ],
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 10),
        PurchaseSummaryCard(itemsTotal: widget.itemsTotal, serviceFee: widget.serviceFee, shippingFee: widget.shippingFee, shippingDiscount: widget.shippingDiscount, voucherDiscount: widget.voucherDiscount, scannedProductSubtotal: widget.scannedProductSubtotal, isOnline: isOnline),
        const SizedBox(height: 10),
        _buildHppToggle(context),
        const SizedBox(height: 10),
        PurchaseOptionalSection(invoiceController: widget.invoiceController, notesController: widget.notesController, proofImagePath: widget.proofImagePath, isOnline: isOnline, onImagePicked: widget.onImagePicked),
        const SizedBox(height: 8),
      ],
    );
  }

  String? _detectCourier(String raw) {
    final code = raw.trim().toUpperCase();
    if (code.length < 2) return null;
    if (code.startsWith('SPX')) return 'Shopee Express';
    if (code.startsWith('JT') || code.startsWith('JP')) return 'J&T';
    if (code.startsWith('JNE') || code.startsWith('CGK')) return 'JNE';
    if (code.startsWith('ID')) return 'ID Express';
    if (code.startsWith('SICEPAT') || code.startsWith('00')) return 'SiCepat';
    if (code.startsWith('ANTER')) return 'AnterAja';
    return null;
  }

  Widget _buildHppToggle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final netTotal = ((widget.itemsTotal > 0 ? widget.itemsTotal : widget.scannedProductSubtotal) + widget.shippingFee - widget.shippingDiscount - widget.voucherDiscount + widget.serviceFee).clamp(0.0, double.infinity);
    final firstItem = widget.items.length == 1 ? widget.items.first : null;
    final netPerUnit = (firstItem != null && firstItem.quantity > 0 && netTotal > 0) ? (netTotal / firstItem.quantity).roundToDouble() : null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.updateHpp ? AppColors.primary.withValues(alpha: 0.5) : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.price_change_outlined, size: 17, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hitung HPP Otomatis dari Nota', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    Text(widget.updateHpp ? 'HPP dihitung otomatis dari Total Pesanan (dibulatkan)' : 'HPP master tetap (tidak berubah)', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Transform.scale(scale: 0.82, child: Switch.adaptive(value: widget.updateHpp, activeThumbColor: Colors.white, activeTrackColor: AppColors.primary, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, onChanged: widget.onUpdateHppChanged)),
            ],
          ),
          if (widget.updateHpp && netPerUnit != null) ...[
            const SizedBox(height: 6),
            Text('Modal bersih masuk: ${CurrencyFormatter.format(netPerUnit)} / ${firstItem!.unitName}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
          ],
        ],
      ),
    );
  }

  Widget _buildModernCard(BuildContext context, {required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _buildSectionLabel(String title) => Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.textMuted));
}
