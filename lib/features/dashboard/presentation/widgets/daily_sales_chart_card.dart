import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/dashboard/presentation/widgets/daily_profit_expense_trend_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/daily_purchase_trend_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/daily_sales_trend_view.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/report/domain/models/report_filter_type.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class DailySalesChartCard extends ConsumerStatefulWidget {
  const DailySalesChartCard({super.key});

  @override
  ConsumerState<DailySalesChartCard> createState() => _DailySalesChartCardState();
}

class _DailySalesChartCardState extends ConsumerState<DailySalesChartCard> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onFilterSelected(ReportFilterType filter) {
    final store = ref.read(authProvider).currentStore;
    if (store != null) {
      HapticFeedback.selectionClick();
      ref.read(reportControllerProvider.notifier).changeFilter(store.id, filter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportState = ref.watch(reportControllerProvider);
    final purchaseState = ref.watch(purchaseControllerProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.16 : 0.03), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildTabPill('Penjualan', 0, const Color(0xFF0F766E)),
                const SizedBox(width: 6),
                _buildTabPill('Pembelian', 1, const Color(0xFF2563EB)),
                const SizedBox(width: 6),
                _buildTabPill('Laba', 2, const Color(0xFF059669)),
                const SizedBox(width: 6),
                _buildTabPill('Pengeluaran', 3, const Color(0xFFDC2626)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_currentPage) {
              0 => DailySalesTrendView(reportState: reportState, onFilterSelected: _onFilterSelected),
              1 => DailyPurchaseTrendView(purchases: purchaseState.purchases, activeFilter: reportState.selectedFilter, onFilterSelected: _onFilterSelected),
              2 => DailyProfitTrendView(reportState: reportState),
              _ => DailyExpenseTrendView(reportState: reportState),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabPill(String title, int page, Color activeColor) {
    final isSelected = _currentPage == page;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _currentPage = page);
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? activeColor : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
