import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';

class PosSplitPaymentCard extends StatelessWidget {
  final double finalAmount;
  final List<PaymentAccountModel> accounts;
  final PaymentAccountModel account1;
  final PaymentAccountModel account2;
  final TextEditingController amount1Ctrl;
  final ValueChanged<PaymentAccountModel> onAccount1Changed;
  final ValueChanged<PaymentAccountModel> onAccount2Changed;

  const PosSplitPaymentCard({
    super.key,
    required this.finalAmount,
    required this.accounts,
    required this.account1,
    required this.account2,
    required this.amount1Ctrl,
    required this.onAccount1Changed,
    required this.onAccount2Changed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final amt1 = CurrencyFormatter.parse(amount1Ctrl.text);
    final amt2 = (finalAmount - amt1).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PEMBAGIAN PEMBAYARAN (SPLIT)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _accDropdown(context, border, account1, onAccount1Changed),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: TextField(
                  controller: amount1Ctrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyTextInputFormatter()],
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain),
                  decoration: InputDecoration(
                    prefixText: 'Rp',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _accDropdown(context, border, account2, onAccount2Changed),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Sisa', style: TextStyle(fontSize: 11, color: context.textSub)),
                      Text(CurrencyFormatter.format(amt2), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _accDropdown(BuildContext context, Color border, PaymentAccountModel current, ValueChanged<PaymentAccountModel> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(10), border: Border.all(color: border)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current.id,
          isExpanded: true,
          dropdownColor: context.surfaceColor,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain),
          items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: (id) {
            if (id == null) return;
            onChanged(accounts.firstWhere((a) => a.id == id));
          },
        ),
      ),
    );
  }
}
