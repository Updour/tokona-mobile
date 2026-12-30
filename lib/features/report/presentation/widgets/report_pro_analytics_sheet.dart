import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/report_insights_dao.dart';
import 'package:tokona/features/report/data/daos/report_pro_dao.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/report/presentation/widgets/report_analytics_breakdown_tabs.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class ReportProAnalyticsSheet extends ConsumerStatefulWidget {
  const ReportProAnalyticsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ReportProAnalyticsSheet(),
    );
  }

  @override
  ConsumerState<ReportProAnalyticsSheet> createState() => _ReportProAnalyticsSheetState();
}

class _ReportProAnalyticsSheetState extends ConsumerState<ReportProAnalyticsSheet> {
  static const _tabs = ['Arus Kas', 'Kategori', 'Kasir', 'Jam Ramai', 'Stok'];
  int _tab = 0;
  bool _loading = true;
  CashFlowSummary _cashFlow = const CashFlowSummary(cashInSales: 0, cashInKasbon: 0, cashOutPurchases: 0);
  double _expenses = 0.0;
  List<PaymentBreakdownRow> _payments = [];
  List<CategoryBreakdownRow> _categories = [];
  List<CashierBreakdownRow> _cashiers = [];
  List<PeakHourPoint> _peakHours = [];
  List<ProductHealthRow> _thinMargin = [];
  List<ProductHealthRow> _deadStock = [];
  List<BatchAgingRow> _batchAging = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final rs = ref.read(reportControllerProvider);
    final db = await AppDatabase.instance.database;
    const dao = ReportProDao();
    const idao = ReportInsightsDao();

    final cf = await dao.getCashFlowSummary(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final pay = await dao.getPaymentMethodBreakdown(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final exp = await const StoreExpenseDao().getTotalByPeriod(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final cats = await idao.getCategoryBreakdown(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final cashiers = await idao.getCashierBreakdown(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final peaks = await idao.getPeakHours(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final thin = await dao.getThinMarginProducts(db, storeId: storeId);
    final staleDays = ref.read(appPreferencesProvider).staleStockDays;
    final dead = await dao.getDeadStockProducts(db, storeId: storeId, days: staleDays);
    final aging = await dao.getBatchAgingHistory(db, storeId: storeId);

    if (!mounted) return;
    setState(() {
      _cashFlow = cf;
      _expenses = exp;
      _payments = pay;
      _categories = cats;
      _cashiers = cashiers;
      _peakHours = peaks;
      _thinMargin = thin;
      _deadStock = dead;
      _batchAging = aging;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final periodLabel = ref.watch(reportControllerProvider).selectedFilter.label;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Analisa Pro & Insight', style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                Text('Periode: $periodLabel', style: TextStyle(fontSize: 11.5, color: context.textSub)),
              ])),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _tabs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, idx) {
                  final active = _tab == idx;
                  return GestureDetector(
                    onTap: () => setState(() => _tab = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: active ? accent : border),
                      ),
                      child: Text(
                        _tabs[idx],
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? accent : context.textSub),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildActiveTab(context, border),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTab(BuildContext context, Color border) {
    final totalPay = _payments.fold<double>(0.0, (acc, p) => acc + p.totalAmount);
    switch (_tab) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _sectionTitle(context, 'Arus Kas Riil (Uang Masuk vs Keluar)'),
          _cashFlowCard(context, border),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Rincian Metode Pembayaran'),
          if (_payments.isEmpty)
            _emptyLine(context, 'Belum ada transaksi di periode ini')
          else
            ..._payments.map((p) => _paymentBar(context, p, totalPay, border)),
        ]);
      case 1:
        return ReportCategoryBreakdownView(items: _categories);
      case 2:
        return ReportCashierBreakdownView(items: _cashiers);
      case 3:
        return ReportPeakHoursView(points: _peakHours);
      default:
        final staleDays = ref.watch(appPreferencesProvider).staleStockDays;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _sectionTitle(context, 'Margin Tipis / Rugi (<= 10%)'),
          if (_thinMargin.isEmpty) _emptyLine(context, 'Semua produk punya margin sehat di atas 10%')
          else ..._thinMargin.map((r) => _healthTile(context, r, isMargin: true, border: border)),
          const SizedBox(height: 14),
          _sectionTitle(context, 'Stok Lambat Laku (> $staleDays Hari)'),
          if (_deadStock.isEmpty) _emptyLine(context, 'Semua stok aktif terjual dalam $staleDays hari terakhir')
          else ..._deadStock.map((r) => _healthTile(context, r, isMargin: false, border: border)),
          const SizedBox(height: 14),
          _sectionTitle(context, 'Riwayat Umur Stok & Batch FIFO'),
          if (_batchAging.isEmpty) _emptyLine(context, 'Belum ada data batch stok (terisi saat terima pembelian)')
          else ..._batchAging.map((b) => _batchAgingTile(context, b, border)),
        ]);
    }
  }

  Widget _sectionTitle(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
      );

  Widget _emptyLine(BuildContext context, String text) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: TextStyle(fontSize: 11.5, color: context.textSub)),
      );

  Widget _cashFlowCard(BuildContext context, Color border) {
    final grossProfit = ref.read(reportControllerProvider).summary.grossProfit;
    final netProfit = grossProfit - _expenses;
    final netCash = _cashFlow.netCashFlow - _expenses;
    final netColor = netCash >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
      child: Column(children: [
        _row(context, 'Uang Masuk (Penjualan Lunas)', CurrencyFormatter.format(_cashFlow.cashInSales), const Color(0xFF10B981)),
        const SizedBox(height: 5),
        _row(context, 'Uang Masuk (Pelunasan Kasbon)', CurrencyFormatter.format(_cashFlow.cashInKasbon), const Color(0xFF38BDF8)),
        const SizedBox(height: 5),
        _row(context, 'Uang Keluar (Kulakan)', CurrencyFormatter.format(_cashFlow.cashOutPurchases), const Color(0xFFEF4444)),
        const SizedBox(height: 5),
        _row(context, 'Pengeluaran Operasional', CurrencyFormatter.format(_expenses), const Color(0xFFEF4444)),
        Divider(height: 16, color: border),
        _row(context, 'Laba Bersih (setelah biaya)', CurrencyFormatter.format(netProfit), netProfit >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444), bold: true),
        const SizedBox(height: 5),
        _row(context, 'Kas Bersih Periode Ini', CurrencyFormatter.format(netCash), netColor, bold: true),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value, Color valueColor, {bool bold = false}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: TextStyle(fontSize: bold ? 12.5 : 11.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: context.textMain))),
          Text(value, style: TextStyle(fontSize: bold ? 13.5 : 12, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      );

  Widget _paymentBar(BuildContext context, PaymentBreakdownRow p, double total, Color border) {
    final pct = total > 0 ? (p.totalAmount / total).clamp(0.0, 1.0) : 0.0;
    final accent = p.method.toUpperCase() == 'KASBON' ? const Color(0xFFF59E0B) : AppColors.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text('${p.method} (${p.txCount}x)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), overflow: TextOverflow.ellipsis)),
          Text('${CurrencyFormatter.format(p.totalAmount)} • ${(pct * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: pct, minHeight: 6, color: accent, backgroundColor: accent.withValues(alpha: 0.14))),
      ]),
    );
  }

  Widget _healthTile(BuildContext context, ProductHealthRow r, {required bool isMargin, required Color border}) {
    final color = isMargin ? (r.marginPct <= 0 ? const Color(0xFFEF4444) : const Color(0xFFF59E0B)) : context.textSub;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.productName, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('Stok ${r.stockBase.toStringAsFixed(0)} ${r.baseUnit} • HPP ${CurrencyFormatter.format(r.costPrice)}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
        ])),
        const SizedBox(width: 8),
        Text(isMargin ? '${r.marginPct.toStringAsFixed(1)}%' : CurrencyFormatter.format(r.stockBase * r.costPrice), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
      ]),
    );
  }

  Widget _batchAgingTile(BuildContext context, BatchAgingRow b, Color border) {
    final df = DateFormat('dd MMM');
    final badgeColor = b.isSoldOut ? const Color(0xFF10B981) : (b.ageDays >= 30 ? const Color(0xFFF59E0B) : const Color(0xFF38BDF8));
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(b.productName, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text('Masuk ${df.format(b.receivedAt)} • Terjual ${b.soldQty.toStringAsFixed(0)}/${b.initialQty.toStringAsFixed(0)} ${b.baseUnit} • HPP ${CurrencyFormatter.format(b.unitCost)}', style: TextStyle(fontSize: 10.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(7)),
          child: Text(b.isSoldOut ? 'Habis' : '${b.ageDays} hari', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: badgeColor)),
        ),
      ]),
    );
  }
}
