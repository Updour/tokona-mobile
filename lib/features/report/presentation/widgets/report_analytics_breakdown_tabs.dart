import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/data/daos/report_insights_dao.dart';

class ReportCategoryBreakdownView extends StatelessWidget {
  final List<CategoryBreakdownRow> items;

  const ReportCategoryBreakdownView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _emptyBox(context, 'Belum ada penjualan per kategori pada periode ini.');
    }
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final total = items.fold<double>(0.0, (s, e) => s + e.revenue);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return Column(
      children: items.map((c) {
        final pct = total > 0 ? (c.revenue / total).clamp(0.0, 1.0) : 0.0;
        final margin = c.revenue > 0 ? (c.profit / c.revenue) * 100 : 0.0;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.subtleBg,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      c.categoryName,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.format(c.revenue)} • ${(pct * 100).toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  color: accent,
                  backgroundColor: accent.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${c.qtySold.toStringAsFixed(0)} terjual • Laba ${CurrencyFormatter.format(c.profit)} (${margin.toStringAsFixed(0)}%)',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: green),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class ReportCashierBreakdownView extends StatelessWidget {
  final List<CashierBreakdownRow> items;

  const ReportCashierBreakdownView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return _emptyBox(context, 'Belum ada transaksi kasir pada periode ini.');
    }
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final total = items.fold<double>(0.0, (s, e) => s + e.revenue);
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);

    return Column(
      children: items.map((c) {
        final pct = total > 0 ? (c.revenue / total).clamp(0.0, 1.0) : 0.0;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.subtleBg,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      c.cashierName,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(c.revenue),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  color: accent,
                  backgroundColor: accent.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${c.txCount} transaksi • Kontribusi ${(pct * 100).toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 10.5, color: context.textSub),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class ReportPeakHoursView extends StatelessWidget {
  final List<PeakHourPoint> points;

  const ReportPeakHoursView({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return _emptyBox(context, 'Belum ada data jam ramai pada periode ini.');
    }
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final peak = points.reduce((a, b) => a.revenue >= b.revenue ? a : b);
    final maxRev = peak.revenue > 0 ? peak.revenue : 1.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Jam Tersibuk: ${peak.hour.toString().padLeft(2, '0')}:00',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent),
              ),
              const Spacer(),
              Text(
                '${peak.txCount}x • ${CurrencyFormatter.format(peak.revenue)}',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textSub),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: points.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final p = points[idx];
                final isTop = p.hour == peak.hour;
                final barH = (p.revenue / maxRev * 92).clamp(8.0, 92.0);
                return SizedBox(
                  width: 38,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${p.txCount}x',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: isTop ? accent : context.textSub),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 22,
                        height: barH,
                        decoration: BoxDecoration(
                          color: isTop ? accent : accent.withValues(alpha: isDark ? 0.30 : 0.25),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        p.hour.toString().padLeft(2, '0'),
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: context.textSub),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Widget _emptyBox(BuildContext context, String msg) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12)),
      child: Text(msg, style: TextStyle(fontSize: 11.5, color: context.textSub)),
    );
