import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/dashboard/presentation/widgets/trend_point_detail_card.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';
import 'package:tokona/features/report/domain/models/report_state.dart';

class DailyProfitTrendView extends ConsumerStatefulWidget {
  final ReportState reportState;
  const DailyProfitTrendView({super.key, required this.reportState});

  @override
  ConsumerState<DailyProfitTrendView> createState() => _DailyProfitTrendViewState();
}

class _DailyProfitTrendViewState extends ConsumerState<DailyProfitTrendView> {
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
    final trends = widget.reportState.dailyTrends;
    final totalProfit = widget.reportState.summary.grossProfit;
    final margin = widget.reportState.summary.profitMargin;
    final accent = context.isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final maxP = trends.isEmpty ? 1.0 : trends.map((d) => d.profit.abs()).reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);
    final display = trends.reversed.take(5).toList();
    final activeIdx = (_selectedIdx ?? 0).clamp(0, display.isEmpty ? 0 : display.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tren Laba Kotor', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain)),
              Text('${widget.reportState.selectedFilter.label} • Margin ${margin.toStringAsFixed(1)}%', style: TextStyle(fontSize: 11, color: context.textSub)),
            ]),
            Text(CurrencyFormatter.format(totalProfit), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accent)),
          ],
        ),
        const SizedBox(height: 10),
        if (display.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(child: Text('Belum ada data laba pada periode ini', style: TextStyle(fontSize: 11.5, color: context.textSub))),
          )
        else ...[
          TrendPointDetailCard(
            dateString: display[activeIdx].dateString,
            totalAmount: display[activeIdx].revenue,
            profitAmount: display[activeIdx].profit,
            accentColor: accent,
            items: _itemsForDate(display[activeIdx].dateString),
          ),
          const SizedBox(height: 10),
          ...display.asMap().entries.map((entry) {
            final idx = entry.key;
            final d = entry.value;
            final ratio = (d.profit.abs() / maxP).clamp(0.05, 1.0);
            final selected = idx == activeIdx;
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedIdx = idx);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: 72, child: Text(d.dateString, style: TextStyle(fontSize: 10.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: selected ? accent : context.textSub))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: context.subtleBg,
                          valueColor: AlwaysStoppedAnimation(d.profit >= 0 ? accent : AppColors.error),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      child: Text(
                        CurrencyFormatter.format(d.profit),
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textMain),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class DailyExpenseTrendView extends ConsumerWidget {
  final ReportState reportState;
  const DailyExpenseTrendView({super.key, required this.reportState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeId = ref.watch(authProvider).currentStore?.id;
    final accent = context.isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    if (storeId == null) return const SizedBox.shrink();

    return FutureBuilder<List<StoreExpenseModel>>(
      future: AppDatabase.instance.database.then(
        (db) => const StoreExpenseDao().getByPeriod(db, storeId: storeId, startDate: reportState.startDate, endDate: reportState.endDate),
      ),
      builder: (context, snap) {
        final rows = snap.data ?? const [];
        final totalExp = rows.fold<double>(0.0, (a, r) => a + r.amount);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Biaya Operasional', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('${reportState.selectedFilter.label} • ${rows.length} catatan', style: TextStyle(fontSize: 11, color: context.textSub)),
                ]),
                Text(CurrencyFormatter.format(totalExp), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accent)),
              ],
            ),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(child: Text('Belum ada biaya operasional pada periode ini', style: TextStyle(fontSize: 11.5, color: context.textSub))),
              )
            else
              ...rows.take(5).map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(r.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain), overflow: TextOverflow.ellipsis)),
                        Text(CurrencyFormatter.format(r.amount), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                      ],
                    ),
                  )),
          ],
        );
      },
    );
  }
}
