import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_bank_transfer_card.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_discount_row.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_payment_method_selector.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_quick_cash_pills.dart';

class PosPaymentSection extends StatelessWidget {
  final double subtotal;
  final double discount;
  final double roundingAmount;
  final double finalAmount;
  final double totalCost;
  final TextEditingController cashController;
  final TextEditingController discountController;
  final List<PaymentAccountModel> accounts;
  final PaymentAccountModel? selectedAccount;
  final bool isKasbonSelected;
  final ValueChanged<PaymentAccountModel> onAccountSelected;
  final VoidCallback onKasbonSelected;
  final ValueChanged<double> onQuickCashSelected;
  final VoidCallback? onSavePendingTransfer;
  final Widget? splitPaymentOverride;

  const PosPaymentSection({
    super.key,
    required this.subtotal,
    required this.discount,
    this.roundingAmount = 0.0,
    required this.finalAmount,
    this.totalCost = 0.0,
    required this.cashController,
    required this.discountController,
    required this.accounts,
    required this.selectedAccount,
    this.isKasbonSelected = false,
    required this.onAccountSelected,
    required this.onKasbonSelected,
    required this.onQuickCashSelected,
    this.onSavePendingTransfer,
    this.splitPaymentOverride,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final cashPaid = CurrencyFormatter.parse(cashController.text);
    final change = cashPaid - finalAmount;
    final isEnough = cashPaid >= finalAmount;
    final isCash = !isKasbonSelected && (selectedAccount == null || selectedAccount!.type == 'cash');
    final borderColor = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final estProfit = finalAmount - totalCost;
    final profitOk = estProfit >= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Subtotal', style: TextStyle(fontSize: 12.5, color: context.textSub)),
              Text(currency.format(subtotal), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
            ],
          ),
          const SizedBox(height: 10),
          PosDiscountRow(
            subtotal: subtotal,
            discount: discount,
            discountController: discountController,
          ),
          if (roundingAmount != 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pembulatan', style: TextStyle(fontSize: 12, color: context.textSub)),
                Text(
                  '${roundingAmount > 0 ? "+" : ""}${currency.format(roundingAmount)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: roundingAmount > 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ],
          if (totalCost > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: (profitOk ? const Color(0xFF10B981) : const Color(0xFFEF4444)).withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Estimasi Laba', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textSub)),
                  Text(
                    '${currency.format(estProfit)}${profitOk ? '' : ' (Rugi)'}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: profitOk ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669)) : const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Divider(height: 22, color: borderColor),
          PosPaymentMethodSelector(
            accounts: accounts,
            selectedAccount: selectedAccount,
            isKasbonSelected: isKasbonSelected,
            onAccountSelected: onAccountSelected,
            onKasbonSelected: onKasbonSelected,
          ),
          const SizedBox(height: 12),
          if (splitPaymentOverride != null)
            splitPaymentOverride!
          else
            AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: isKasbonSelected
                ? _buildKasbonCard(context, currency, isDark)
                : isCash
                    ? _buildCashSection(context, isEnough, change, currency, borderColor, isDark)
                    : (selectedAccount != null
                        ? PosBankTransferCard(
                            key: ValueKey(selectedAccount!.id),
                            account: selectedAccount!,
                            currency: currency,
                            amount: finalAmount,
                            onSavePendingTransfer: onSavePendingTransfer,
                          )
                        : const SizedBox.shrink()),
          ),
        ],
      ),
    );
  }

  Widget _buildCashSection(BuildContext context, bool isEnough, double change, NumberFormat currency, Color borderColor, bool isDark) {
    final statusColor = isEnough ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    return Column(
      key: const ValueKey('cash'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Uang Diterima', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textSub)),
        const SizedBox(height: 6),
        TextField(
          controller: cashController,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyTextInputFormatter()],
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.textSub),
            hintText: '0',
            suffixIcon: cashController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded, size: 17, color: context.textSub),
                    onPressed: cashController.clear,
                    tooltip: 'Hapus nominal',
                  )
                : null,
            filled: true,
            fillColor: context.subtleBg,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
          ),
        ),
        const SizedBox(height: 8),
        PosQuickCashPills(finalAmount: finalAmount, onQuickCashSelected: onQuickCashSelected),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.30)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(isEnough ? 'Kembalian' : 'Kurang', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor)),
            Text(
              currency.format(change.abs()),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: isEnough ? statusColor : const Color(0xFFEF4444)),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _buildKasbonCard(BuildContext context, NumberFormat currency, bool isDark) {
    const amber = Color(0xFFF59E0B);
    return Container(
      key: const ValueKey('kasbon'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: amber.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.handshake_rounded, color: amber, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Penjualan Tempo (Kasbon)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
                const SizedBox(height: 2),
                Text('Tagihan ${currency.format(finalAmount)} dicatat ke piutang pelanggan.', style: TextStyle(fontSize: 11, color: context.textSub)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
