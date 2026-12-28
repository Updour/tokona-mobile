import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PurchaseStickyBottomBar extends StatelessWidget {
  final double grandTotal;
  final bool isSubmitting;
  final bool isScanning;
  final VoidCallback onSubmit;

  const PurchaseStickyBottomBar({
    super.key,
    required this.grandTotal,
    required this.isSubmitting,
    this.isScanning = false,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        border: Border(top: BorderSide(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Total Pesanan', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                Text(
                  CurrencyFormatter.format(grandTotal),
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.primary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: (isSubmitting || isScanning) ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
                  disabledForegroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: (isSubmitting || isScanning)
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                          const SizedBox(width: 8),
                          Text(isSubmitting ? 'Menyimpan...' : 'Membaca Struk...', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        ],
                      )
                    : const Text('Tambah Stok', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
