import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';

class PurchaseFinancialSummaryCard extends StatelessWidget {
  final PurchaseModel purchase;

  const PurchaseFinancialSummaryCard({super.key, required this.purchase});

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
          _buildRow(context, 'Subtotal Barang', CurrencyFormatter.format(purchase.totalAmount)),
          if (purchase.shippingFee > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Ongkos Kirim', '+ ${CurrencyFormatter.format(purchase.shippingFee)}'),
          ],
          if (purchase.shippingDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Diskon Pengiriman', '- ${CurrencyFormatter.format(purchase.shippingDiscount)}', valueColor: const Color(0xFF16A34A)),
          ],
          if (purchase.voucherDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Voucher Belanja', '- ${CurrencyFormatter.format(purchase.voucherDiscount)}', valueColor: const Color(0xFF16A34A)),
          ],
          if (purchase.serviceFee > 0) ...[
            const SizedBox(height: 6),
            _buildRow(context, 'Biaya Layanan', '+ ${CurrencyFormatter.format(purchase.serviceFee)}'),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: context.isDark ? Colors.white12 : AppColors.border),
          ),
          _buildRow(context, 'Total Belanja', CurrencyFormatter.format(purchase.grandTotal), isBold: true),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 13.5 : 12,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isBold ? context.textMain : context.textSub,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 15 : 12,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? (isBold ? context.primaryColor : context.textMain),
          ),
        ),
      ],
    );
  }
}
