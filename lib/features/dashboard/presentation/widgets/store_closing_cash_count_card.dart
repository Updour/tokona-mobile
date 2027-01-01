import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class StoreClosingCashCountCard extends StatelessWidget {
  final double expectedCash;
  final TextEditingController actualCashCtrl;
  final VoidCallback onChanged;

  const StoreClosingCashCountCard({
    super.key,
    required this.expectedCash,
    required this.actualCashCtrl,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final hasInput = actualCashCtrl.text.trim().isNotEmpty;
    final actual = CurrencyFormatter.parse(actualCashCtrl.text);
    final diff = actual - expectedCash;

    Color statusColor = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    String statusText = 'Cocok (Pas)';
    if (diff > 0.5) {
      statusColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      statusText = 'Lebih +${CurrencyFormatter.format(diff)}';
    } else if (diff < -0.5) {
      statusColor = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      statusText = 'Kurang -${CurrencyFormatter.format(diff.abs())}';
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('HITUNG UANG LACI (CASH COUNT)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.5)),
              InkWell(
                onTap: () {
                  actualCashCtrl.text = CurrencyFormatter.formatNumber(expectedCash);
                  onChanged();
                },
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text('Pas (${CurrencyFormatter.format(expectedCash)})', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: actualCashCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyTextInputFormatter()],
            onChanged: (_) => onChanged(),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain),
            decoration: InputDecoration(
              labelText: 'Uang Tunai Fisik di Laci',
              prefixText: 'Rp',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          if (hasInput) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Selisih Laci:', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                Text(statusText, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: statusColor)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
