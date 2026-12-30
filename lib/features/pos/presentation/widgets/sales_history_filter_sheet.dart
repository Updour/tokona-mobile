import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/pos/domain/models/sale_history_state.dart';

class SalesHistoryFilterSheet extends StatelessWidget {
  final SaleHistoryState state;
  final ValueChanged<SaleDateFilter> onDateFilterChanged;
  final VoidCallback onPickCustomDates;
  final ValueChanged<String> onPaymentMethodChanged;
  final VoidCallback onResetFilter;

  const SalesHistoryFilterSheet({
    super.key,
    required this.state,
    required this.onDateFilterChanged,
    required this.onPickCustomDates,
    required this.onPaymentMethodChanged,
    required this.onResetFilter,
  });

  static Future<void> show(
    BuildContext context, {
    required SaleHistoryState state,
    required ValueChanged<SaleDateFilter> onDateFilterChanged,
    required VoidCallback onPickCustomDates,
    required ValueChanged<String> onPaymentMethodChanged,
    required VoidCallback onResetFilter,
  }) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => SalesHistoryFilterSheet(
          state: state,
          onDateFilterChanged: onDateFilterChanged,
          onPickCustomDates: onPickCustomDates,
          onPaymentMethodChanged: onPaymentMethodChanged,
          onResetFilter: onResetFilter,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final methods = const [
      ('ALL', 'Semua'),
      ('CASH', 'Tunai'),
      ('QRIS', 'QRIS'),
      ('TRANSFER', 'Transfer'),
      ('KASBON', 'Kasbon'),
    ];

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.10), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.tune_rounded, color: accent, size: 17),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Filter Penjualan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onResetFilter();
                    Navigator.of(context).pop();
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: isDark ? 0.18 : 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.28)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.restart_alt_rounded, size: 13, color: AppColors.error),
                        SizedBox(width: 4),
                        Text('Reset', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w800, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: border),
            const SizedBox(height: 14),
            Text('PERIODE TRANSAKSI', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5, color: context.textSub, letterSpacing: 0.6)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...SaleDateFilter.values.where((f) => f != SaleDateFilter.custom).map((f) => _pillChip(
                      context,
                      label: f.label,
                      selected: state.dateFilter == f,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onDateFilterChanged(f);
                        Navigator.of(context).pop();
                      },
                    )),
                _pillChip(
                  context,
                  label: state.dateFilter == SaleDateFilter.custom && state.customStartDate != null
                      ? '${DateFormat('dd/MM').format(state.customStartDate!)}–${DateFormat('dd/MM').format(state.customEndDate!)}'
                      : 'Pilih Tanggal',
                  icon: Icons.date_range_rounded,
                  selected: state.dateFilter == SaleDateFilter.custom,
                  onTap: () {
                    Navigator.of(context).pop();
                    onPickCustomDates();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('METODE BAYAR', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5, color: context.textSub, letterSpacing: 0.6)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: methods
                  .map((m) => _pillChip(
                        context,
                        label: m.$2,
                        selected: state.paymentMethodFilter == m.$1,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onPaymentMethodChanged(m.$1);
                          Navigator.of(context).pop();
                        },
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pillChip(BuildContext context, {required String label, IconData? icon, required bool selected, required VoidCallback onTap}) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.subtleBg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: selected ? AppColors.primary : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 13.5, color: selected ? Colors.white : context.textSub), const SizedBox(width: 5)],
            Text(label, style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? Colors.white : context.textMain)),
          ],
        ),
      ),
    );
  }
}
