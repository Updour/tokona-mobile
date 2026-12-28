import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/data/services/marketplace_receipt_ocr_service.dart';

class PurchaseAiAutofillCard extends StatefulWidget {
  final TextEditingController? serviceFeeController;
  final TextEditingController? shippingFeeController;
  final TextEditingController? shippingDiscountController;
  final TextEditingController? voucherDiscountController;
  final TextEditingController? invoiceController;
  final ValueChanged<MarketplaceReceiptOcrResult>? onReceiptScanned;
  final ValueChanged<bool>? onScanningChanged;
  final VoidCallback? onChanged;

  const PurchaseAiAutofillCard({
    super.key,
    this.serviceFeeController,
    this.shippingFeeController,
    this.shippingDiscountController,
    this.voucherDiscountController,
    this.invoiceController,
    this.onReceiptScanned,
    this.onScanningChanged,
    this.onChanged,
  });

  @override
  State<PurchaseAiAutofillCard> createState() => _PurchaseAiAutofillCardState();
}

class _PurchaseAiAutofillCardState extends State<PurchaseAiAutofillCard> {
  ImageSource? _activeSource;

  Future<void> _scanWithAi(ImageSource source) async {
    if (_activeSource != null) return;
    setState(() => _activeSource = source);
    widget.onScanningChanged?.call(true);
    try {
      final result = await MarketplaceReceiptOcrService.pickAndScan(context, preferredSource: source);
      if (!mounted || result == null) return;
      final hasData = result.hasAnyValue ||
          (result.productSubtotal ?? 0) > 0 ||
          (result.totalOrder ?? 0) > 0 ||
          (result.storeName?.isNotEmpty ?? false) ||
          (result.itemName?.isNotEmpty ?? false);
      if (!hasData) {
        AppToast.showWarning(context, 'Rincian tidak terbaca dari gambar. Pastikan screenshot jelas.');
        return;
      }
      if (result.shippingFee != null) widget.shippingFeeController?.text = CurrencyFormatter.formatNumber(result.shippingFee!);
      if (result.shippingDiscount != null) widget.shippingDiscountController?.text = CurrencyFormatter.formatNumber(result.shippingDiscount!);
      if (result.voucherDiscount != null) widget.voucherDiscountController?.text = CurrencyFormatter.formatNumber(result.voucherDiscount!);
      if (result.serviceFee != null) widget.serviceFeeController?.text = CurrencyFormatter.formatNumber(result.serviceFee!);
      if (result.orderNumber != null && result.orderNumber!.isNotEmpty && widget.invoiceController != null) {
        widget.invoiceController!.text = result.orderNumber!;
      }
      widget.onReceiptScanned?.call(result);
      widget.onChanged?.call();
      AppToast.showSuccess(context, 'Data nota berhasil diisi otomatis');
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal memindai nota: $e');
    } finally {
      if (mounted) {
        setState(() => _activeSource = null);
        widget.onScanningChanged?.call(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(child: _buildSourceBtn(ImageSource.camera, Icons.camera_alt_outlined, 'Kamera', isDark)),
        const SizedBox(width: 8),
        Expanded(child: _buildSourceBtn(ImageSource.gallery, Icons.photo_library_outlined, 'Galeri', isDark)),
      ],
    );
  }

  Widget _buildSourceBtn(ImageSource source, IconData icon, String label, bool isDark) {
    final isLoading = _activeSource == source;
    final disabled = _activeSource != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : () => _scanWithAi(source),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withValues(alpha: isDark ? 0.38 : 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
              else
                Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(isLoading ? 'Membaca...' : label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}
