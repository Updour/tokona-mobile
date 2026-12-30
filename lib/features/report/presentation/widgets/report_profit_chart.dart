import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/dashboard/presentation/widgets/trend_point_detail_card.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/report/domain/models/daily_trend_point.dart';

class ReportProfitChart extends ConsumerStatefulWidget {
  final List<DailyTrendPoint> points;
  const ReportProfitChart({super.key, required this.points});

  @override
  ConsumerState<ReportProfitChart> createState() => _ReportProfitChartState();
}

class _ReportProfitChartState extends ConsumerState<ReportProfitChart> {
  int? _selectedIdx;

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
    return map.entries.map((e) => (name: e.key, qty: e.value.qty, total: e.value.total)).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();

    final maxVal = points.fold<double>(1.0, (m, p) => p.revenue > m ? p.revenue : m);
    final activeIdx = (_selectedIdx ?? (points.length - 1)).clamp(0, points.length - 1);
    final selectedPoint = points[activeIdx];
    final isDark = context.isDark;
    final gridColor = isDark ? Colors.white10 : const Color(0xFFE2E8F0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gridColor, width: 0.8),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tren Omset & Laba', style: AppTypography.labelMedium.copyWith(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
              Row(children: [
                _legend(context.primaryColor, 'Omset'),
                const SizedBox(width: 6),
                _legend(const Color(0xFF10B981), 'Laba'),
              ]),
            ],
          ),
          const SizedBox(height: 10),
          TrendPointDetailCard(
            dateString: selectedPoint.dateString,
            totalAmount: selectedPoint.revenue,
            profitAmount: selectedPoint.profit,
            accentColor: context.primaryColor,
            items: _itemsForDate(selectedPoint.dateString),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 118,
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(3, (_) => Divider(height: 1, color: gridColor.withValues(alpha: 0.6))),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: points.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final p = entry.value;
                    final isSelected = idx == activeIdx;
                    final revRatio = (p.revenue / maxVal).clamp(0.08, 1.0);
                    final profitRatio = (p.profit / maxVal).clamp(0.06, 1.0);
                    final shortDate = p.dateString.length >= 10
                        ? '${p.dateString.substring(8, 10)}/${p.dateString.substring(5, 7)}'
                        : p.dateString;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedIdx = idx);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _bar(revRatio, isSelected ? context.primaryColor : context.primaryColor.withValues(alpha: 0.55)),
                                    const SizedBox(width: 4),
                                    _bar(profitRatio, isSelected ? const Color(0xFF10B981) : const Color(0xFF10B981).withValues(alpha: 0.55)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                shortDate,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                                  color: isSelected ? context.primaryColor : context.textSub,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(double ratio, Color color) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 20, minWidth: 8),
        child: FractionallySizedBox(
          heightFactor: ratio,
          child: Container(width: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6))),
        ),
      );

  Widget _legend(Color color, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w700)),
        ]),
      );
}
