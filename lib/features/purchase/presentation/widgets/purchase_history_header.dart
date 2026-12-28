import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PurchaseHistoryHeader extends StatelessWidget {
  final int count;
  final bool isSearchVisible;
  final VoidCallback onToggleSearch;
  final VoidCallback onAddPurchase;
  final VoidCallback onClose;

  const PurchaseHistoryHeader({
    super.key,
    required this.count,
    required this.isSearchVisible,
    required this.onToggleSearch,
    required this.onAddPurchase,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(Icons.receipt_long_rounded, color: accent, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat Pembelian',
                style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text('$count transaksi tercatat', style: TextStyle(fontSize: 11.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        _iconBtn(
          icon: isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded,
          color: isSearchVisible ? accent : context.textMain,
          bg: isSearchVisible ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
          tooltip: 'Cari Faktur / Resi',
          onTap: onToggleSearch,
        ),
        const SizedBox(width: 6),
        _iconBtn(
          icon: Icons.add_rounded,
          color: Colors.white,
          bg: AppColors.primary,
          tooltip: 'Catat Belanja Baru',
          onTap: onAddPurchase,
        ),
        const SizedBox(width: 6),
        _iconBtn(
          icon: Icons.close_rounded,
          color: context.textSub,
          bg: context.subtleBg,
          tooltip: 'Tutup',
          onTap: onClose,
        ),
      ],
    );
  }

  Widget _iconBtn({required IconData icon, required Color color, required Color bg, required String tooltip, required VoidCallback onTap}) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(width: 36, height: 36, child: Icon(icon, color: color, size: 19)),
        ),
      ),
    );
  }
}

class PurchaseHistorySummaryStrip extends StatelessWidget {
  final double totalSpend;
  final int trackedCount;
  final int activeCount;

  const PurchaseHistorySummaryStrip({
    super.key,
    required this.totalSpend,
    required this.trackedCount,
    required this.activeCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final divider = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: divider),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: _metricCol(context, 'Total Belanja', CurrencyFormatter.format(totalSpend), isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
          Container(width: 1, height: 28, color: divider),
          Expanded(child: _metricCol(context, 'Ada Resi', '$trackedCount', context.textMain)),
          Container(width: 1, height: 28, color: divider),
          Expanded(child: _metricCol(context, 'Berjalan', '$activeCount', activeCount > 0 ? const Color(0xFFF59E0B) : context.textSub)),
        ],
      ),
    );
  }

  Widget _metricCol(BuildContext context, String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: valueColor)),
          ),
        ],
      ),
    );
  }
}
