import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/dashboard/presentation/widgets/sales_chart_header.dart';
import 'package:tokona/features/report/domain/models/report_filter_type.dart';

class PurchaseChartHeader extends StatelessWidget {
  final double totalSpend;
  final ReportFilterType activeFilter;
  final ChartMode chartMode;
  final AnimationController pulseController;
  final ValueChanged<ChartMode> onChartModeChanged;
  final ValueChanged<ReportFilterType> onFilterSelected;

  const PurchaseChartHeader({
    super.key,
    required this.totalSpend,
    required this.activeFilter,
    required this.chartMode,
    required this.pulseController,
    required this.onChartModeChanged,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shopping_bag_outlined, size: 17, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Tren Pembelian', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 5),
                    _buildPulsingLiveBadge(),
                  ],
                ),
                Row(
                  children: [
                    Text(activeFilter.label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF2563EB))),
                    const SizedBox(width: 4),
                    Text('• ${CurrencyFormatter.format(totalSpend)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildChartModeSwitch(),
            const SizedBox(width: 2),
            _buildThreeDotsMenu(),
          ],
        ),
      ],
    );
  }

  Widget _buildPulsingLiveBadge() {
    return AnimatedBuilder(
      animation: pulseController,
      builder: (context, _) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF3B82F6),
          boxShadow: [
            BoxShadow(color: const Color(0xFF3B82F6).withValues(alpha: 0.3 + 0.5 * pulseController.value), blurRadius: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildChartModeSwitch() {
    return Builder(builder: (context) {
      final isDark = context.isDark;
      final border = isDark ? Colors.white12 : AppColors.border;
      return Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _modeBtn(context, Icons.show_chart_rounded, ChartMode.line),
            _modeBtn(context, Icons.bar_chart_rounded, ChartMode.bar),
            _modeBtn(context, Icons.pie_chart_outline_rounded, ChartMode.pie),
          ],
        ),
      );
    });
  }

  Widget _modeBtn(BuildContext context, IconData icon, ChartMode mode) {
    final isSelected = chartMode == mode;
    final isDark = context.isDark;
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onChartModeChanged(mode);
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4.5),
        decoration: BoxDecoration(
          color: isSelected ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.08), blurRadius: 4)] : null,
        ),
        child: Icon(icon, size: 15, color: isSelected ? const Color(0xFF3B82F6) : context.textSub),
      ),
    );
  }

  Widget _buildThreeDotsMenu() {
    const filters = [
      ReportFilterType.today,
      ReportFilterType.last7Days,
      ReportFilterType.thisMonth,
      ReportFilterType.thisYear,
    ];

    return PopupMenuButton<ReportFilterType>(
      initialValue: activeFilter,
      icon: const Icon(Icons.more_vert_rounded, size: 19, color: AppColors.textSecondary),
      padding: EdgeInsets.zero,
      tooltip: 'Pilih Periode',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: onFilterSelected,
      itemBuilder: (context) {
        return filters.map((f) {
          final isSelected = activeFilter == f;
          return PopupMenuItem<ReportFilterType>(
            value: f,
            height: 38,
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  size: 15,
                  color: isSelected ? const Color(0xFF2563EB) : AppColors.textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  f.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF2563EB) : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}

