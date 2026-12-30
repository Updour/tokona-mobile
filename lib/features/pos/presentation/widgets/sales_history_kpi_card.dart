import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_history_state.dart';

class SalesHistoryKpiCard extends StatelessWidget {
  final SaleHistoryState state;

  const SalesHistoryKpiCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final validSales = state.sales.where((s) => !s.isVoided).toList();
    final totalProfit = validSales.fold<double>(0.0, (sum, s) => sum + s.totalProfit);
    final avgBasket = state.totalCount > 0 ? state.totalRevenue / state.totalCount : 0.0;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF13222F), const Color(0xFF0F2625)]
              : [const Color(0xFFF0FDFA), Colors.white],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: (isDark ? accent : AppColors.primary).withValues(alpha: isDark ? 0.24 : 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'TOTAL OMZET VALID',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : AppColors.primary).withValues(alpha: isDark ? 0.08 : 0.09),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${state.totalCount} Nota',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(state.totalRevenue),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: context.textMain, letterSpacing: -0.5),
            ),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _miniStat(context, 'Est. Laba', '+${CurrencyFormatter.format(totalProfit)}', green),
              ),
              Container(width: 1, height: 22, color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
              Expanded(
                child: _miniStat(context, 'Rata-rata / Nota', CurrencyFormatter.format(avgBasket), context.textMain, alignEnd: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value, Color color, {bool alignEnd = false}) => Padding(
        padding: EdgeInsets.only(left: alignEnd ? 10 : 0, right: alignEnd ? 0 : 10),
        child: Column(
          crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: context.textSub)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      );
}
