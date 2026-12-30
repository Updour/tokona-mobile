import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/dashboard/presentation/widgets/sales_chart_header.dart';
import 'package:tokona/features/dashboard/presentation/widgets/sales_pie_chart_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/sales_trend_chart_painter.dart';
import 'package:tokona/features/dashboard/presentation/widgets/trend_point_detail_card.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/report/domain/models/daily_trend_point.dart';
import 'package:tokona/features/report/domain/models/report_filter_type.dart';
import 'package:tokona/features/report/domain/models/report_state.dart';

class DailySalesTrendView extends ConsumerStatefulWidget {
  final ReportState reportState;
  final ValueChanged<ReportFilterType> onFilterSelected;

  const DailySalesTrendView({
    super.key,
    required this.reportState,
    required this.onFilterSelected,
  });

  @override
  ConsumerState<DailySalesTrendView> createState() => _DailySalesTrendViewState();
}

class _DailySalesTrendViewState extends ConsumerState<DailySalesTrendView> with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _pulseController;
  late final Animation<double> _enterAnimation;
  final ScrollController _scrollController = ScrollController();
  int? _selectedIndex;
  ChartMode _chartMode = ChartMode.line;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
    _enterAnimation = CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic);
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _enterController.forward();
  }

  @override
  void dispose() {
    _enterController.dispose();
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trends = widget.reportState.dailyTrends;
    final totalRevenue = trends.fold(0.0, (acc, t) => acc + t.revenue);
    final activeFilter = widget.reportState.selectedFilter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SalesChartHeader(
          totalRevenue: totalRevenue,
          activeFilter: activeFilter,
          chartMode: _chartMode,
          pulseController: _pulseController,
          onChartModeChanged: (m) => setState(() => _chartMode = m),
          onFilterSelected: widget.onFilterSelected,
        ),
        const SizedBox(height: 12),
        if (_chartMode == ChartMode.pie)
          SalesPieChartView(products: widget.reportState.topProducts)
        else if (trends.isEmpty || totalRevenue <= 0)
          _buildEmptyState()
        else
          _buildScrollableChart(trends),
      ],
    );
  }

  Widget _buildScrollableChart(List<DailyTrendPoint> trends) {
    final activeIndex = _selectedIndex ?? (trends.length - 1);
    final selectedPoint = (activeIndex >= 0 && activeIndex < trends.length) ? trends[activeIndex] : trends.last;

    return LayoutBuilder(
      builder: (context, constraints) {
        final slotW = math.max(46.0, constraints.maxWidth / math.max(1, trends.length));
        final chartW = math.max(constraints.maxWidth, slotW * trends.length);

        return Column(
          children: [
            TrendPointDetailCard(
              dateString: selectedPoint.dateString,
              totalAmount: selectedPoint.revenue,
              profitAmount: selectedPoint.profit,
              accentColor: context.isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
              items: _itemsForDate(selectedPoint.dateString),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: SizedBox(
                width: chartW,
                child: Column(
                  children: [
                    GestureDetector(
                      onTapDown: (d) => _handleTouch(d.localPosition.dx, slotW, trends.length),
                      onPanUpdate: (d) => _handleTouch(d.localPosition.dx, slotW, trends.length),
                      onPanEnd: (_) => setState(() => _selectedIndex = null),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_enterAnimation, _pulseController]),
                        builder: (ctx, _) => SizedBox(
                          height: 125,
                          width: chartW,
                          child: CustomPaint(
                            painter: SalesTrendChartPainter(
                              points: trends,
                              animationProgress: _enterAnimation.value,
                              pulseProgress: _pulseController.value,
                              selectedIndex: _selectedIndex,
                              isBarChart: _chartMode == ChartMode.bar,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildLabelsRow(trends, activeIndex, slotW),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleTouch(double localX, double slotW, int count) {
    if (count <= 0) return;
    final idx = (localX / slotW).floor().clamp(0, count - 1);
    if (_selectedIndex != idx) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = idx);
    }
  }

  Widget _buildEmptyState() {
    return Container(
      height: 130,
      width: double.infinity,
      alignment: Alignment.center,
      child: const Text('Belum ada transaksi di periode ini', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
    );
  }

  List<TrendDetailItem> _itemsForDate(String dateKey) {
    final df = DateFormat('yyyy-MM-dd');
    final sales = ref.watch(saleHistoryControllerProvider).sales;
    final map = <String, ({double qty, double total})>{};
    for (final s in sales) {
      if (s.isVoided || s.status.toUpperCase() == 'PENDING_TRANSFER') continue;
      if (df.format(s.createdAt) != dateKey) continue;
      for (final it in s.items) {
        final name = it.productName ?? 'Produk';
        final prev = map[name];
        map[name] = (qty: (prev?.qty ?? 0) + it.quantity, total: (prev?.total ?? 0) + it.subtotal);
      }
    }
    final list = map.entries.map((e) => (name: e.key, qty: e.value.qty, total: e.value.total)).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return list;
  }

  Widget _buildLabelsRow(List<DailyTrendPoint> trends, int activeIndex, double slotW) {
    return Row(
      children: trends.asMap().entries.map((entry) {
        final isSelected = entry.key == activeIndex;
        final label = _extractShortDay(entry.value.dateString);
        return SizedBox(
          width: slotW,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              color: isSelected ? const Color(0xFF0F766E) : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        );
      }).toList(),
    );
  }

  String _extractShortDay(String raw) {
    final parts = raw.split('-');
    return parts.length == 3 ? '${parts[2]}/${parts[1]}' : raw;
  }
}
