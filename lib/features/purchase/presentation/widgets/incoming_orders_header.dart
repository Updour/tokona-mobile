import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class IncomingOrdersHeader extends StatelessWidget {
  final int count;
  final bool isSearchVisible;
  final bool hasActiveFilter;
  final VoidCallback onToggleSearch;
  final VoidCallback onOpenFilter;
  final VoidCallback onOpenRefund;
  final VoidCallback onClose;

  const IncomingOrdersHeader({
    super.key,
    required this.count,
    required this.isSearchVisible,
    required this.hasActiveFilter,
    required this.onToggleSearch,
    required this.onOpenFilter,
    required this.onOpenRefund,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final activeBg = AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: activeBg, borderRadius: BorderRadius.circular(13)),
          child: Icon(Icons.inventory_2_rounded, color: accent, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pesanan Masuk', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('$count pesanan aktif', style: TextStyle(fontSize: 11.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        _btn(isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded, isSearchVisible ? accent : context.textMain, isSearchVisible ? activeBg : context.subtleBg, 'Cari Resi', onToggleSearch),
        const SizedBox(width: 6),
        _btn(Icons.tune_rounded, hasActiveFilter ? accent : context.textMain, hasActiveFilter ? activeBg : context.subtleBg, 'Filter', onOpenFilter),
        const SizedBox(width: 6),
        _btn(Icons.currency_exchange_rounded, isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706), const Color(0xFFD97706).withValues(alpha: isDark ? 0.18 : 0.10), 'Refund', onOpenRefund),
        const SizedBox(width: 6),
        _btn(Icons.close_rounded, context.textSub, context.subtleBg, 'Tutup', onClose),
      ],
    );
  }

  Widget _btn(IconData icon, Color color, Color bg, String tip, VoidCallback onTap) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Tooltip(message: tip, child: SizedBox(width: 34, height: 34, child: Icon(icon, color: color, size: 18))),
        ),
      );
}

class IncomingOrdersSummaryStrip extends StatelessWidget {
  final double totalValue;
  final int poCount;
  final int shipCount;

  const IncomingOrdersSummaryStrip({
    super.key,
    required this.totalValue,
    required this.poCount,
    required this.shipCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: borderColor)),
      child: Row(
        children: [
          Expanded(flex: 2, child: _col(context, 'Total Nilai', CurrencyFormatter.format(totalValue), accent)),
          Container(width: 1, height: 24, color: borderColor),
          Expanded(child: _col(context, 'PO', '$poCount', isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706))),
          Container(width: 1, height: 24, color: borderColor),
          Expanded(child: _col(context, 'Kirim', '$shipCount', isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7))),
        ],
      ),
    );
  }

  Widget _col(BuildContext context, String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color))),
          ],
        ),
      );
}
