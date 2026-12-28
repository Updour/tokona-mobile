import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PurchaseSummaryCard extends StatelessWidget {
  final double itemsTotal;
  final double serviceFee;
  final double shippingFee;
  final double shippingDiscount;
  final double voucherDiscount;
  final double scannedProductSubtotal;
  final bool isOnline;

  const PurchaseSummaryCard({
    super.key,
    required this.itemsTotal,
    required this.serviceFee,
    required this.shippingFee,
    this.shippingDiscount = 0.0,
    this.voucherDiscount = 0.0,
    this.scannedProductSubtotal = 0.0,
    required this.isOnline,
  });

  double get effectiveItemsTotal => itemsTotal > 0 ? itemsTotal : scannedProductSubtotal;
  double get totalDiscount => shippingDiscount + voucherDiscount;
  double get rawGrandTotal => effectiveItemsTotal + shippingFee - shippingDiscount - voucherDiscount + serviceFee;
  double get grandTotal => rawGrandTotal.clamp(0.0, double.infinity);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.isDark ? Colors.white12 : AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Column(
        children: [
          _buildRow(context, itemsTotal > 0 ? 'Subtotal Produk' : (scannedProductSubtotal > 0 ? 'Subtotal Produk (Struk)' : 'Subtotal Produk'), CurrencyFormatter.format(effectiveItemsTotal), isBold: false),
          if (isOnline && shippingFee > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Subtotal Pengiriman', '+ ${CurrencyFormatter.format(shippingFee)}', color: context.textSub),
          ],
          if (isOnline && shippingDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Diskon Pengiriman', '- ${CurrencyFormatter.format(shippingDiscount)}', color: const Color(0xFFDC2626)),
          ],
          if (isOnline && voucherDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Voucher Digunakan', '- ${CurrencyFormatter.format(voucherDiscount)}', color: const Color(0xFFDC2626)),
          ],
          if (isOnline && serviceFee > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Biaya Layanan', '+ ${CurrencyFormatter.format(serviceFee)}', color: context.textSub),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: context.isDark ? Colors.white12 : AppColors.border),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Pesanan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textMain),
              ),
              Text(
                CurrencyFormatter.format(grandTotal),
                style: TextStyle(
                  fontSize: 16.5,
                  color: context.primaryColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (rawGrandTotal < 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Total barang (${CurrencyFormatter.format(effectiveItemsTotal)}) lebih kecil dari potongan voucher & diskon (${CurrencyFormatter.format(totalDiscount)}). Sesuaikan jumlah/harga barang atau diskon.',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (totalDiscount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A).withValues(alpha: context.isDark ? 0.20 : 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: context.isDark ? 0.35 : 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, size: 15, color: Color(0xFF16A34A)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Hemat ${CurrencyFormatter.format(totalDiscount)} pada pesanan ini',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value, {Color? color, bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: context.textSub)),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color ?? context.textMain,
          ),
        ),
      ],
    );
  }
}
