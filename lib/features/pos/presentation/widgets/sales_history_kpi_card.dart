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
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: isDark ? 0.32 : 0.20)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Omzet Valid', style: TextStyle(fontSize: 10.5, color: accent, fontWeight: FontWeight.w700)),
              const SizedBox(height: 1),
              Text(CurrencyFormatter.format(state.totalRevenue), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: isDark ? Colors.white : AppColors.primaryDark)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.20)),
            ),
            child: Text('${state.totalCount} Nota', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
          ),
        ],
      ),
    );
  }
}
