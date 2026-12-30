import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/report/presentation/widgets/financial_statement_views.dart';

class FinancialStatementSheet extends ConsumerStatefulWidget {
  const FinancialStatementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FinancialStatementSheet(),
    );
  }

  @override
  ConsumerState<FinancialStatementSheet> createState() => _FinancialStatementSheetState();
}

class _FinancialStatementSheetState extends ConsumerState<FinancialStatementSheet> {
  static const _tabs = ['Laba Rugi', 'Neraca', 'Buku Kas'];
  int _tab = 0;
  bool _loading = true;
  ProfitLossData _pl = ProfitLossData.empty;
  BalanceSheetData _bs = BalanceSheetData.empty;
  List<CashLedgerRow> _ledger = [];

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
    const dao = FinancialStatementDao();
    final pl = await dao.getProfitLoss(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final bs = await dao.getBalanceSheet(db, storeId: storeId);
    final ledger = await dao.getCashLedger(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    if (!mounted) return;
    setState(() {
      _pl = pl;
      _bs = bs;
      _ledger = ledger;
      _loading = false;
    });
  }

  Future<void> _copyAccountingCsv() async {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer();
    if (_tab == 0) {
      buf.writeln('Kode Akun,Nama Akun,Nominal');
      buf.writeln('4-100,Penjualan Kotor,${_pl.grossSales.toStringAsFixed(0)}');
      buf.writeln('4-200,Diskon,-${_pl.discountTotal.toStringAsFixed(0)}');
      buf.writeln('4-000,Omset Bersih,${_pl.netSales.toStringAsFixed(0)}');
      buf.writeln('5-100,HPP,-${_pl.cogs.toStringAsFixed(0)}');
      buf.writeln('4-900,Laba Kotor,${_pl.grossProfit.toStringAsFixed(0)}');
      buf.writeln('4-300,Laba CO Order,${_pl.coOrderProfit.toStringAsFixed(0)}');
      buf.writeln('6-100,Beban Operasional,-${_pl.operatingExpenses.toStringAsFixed(0)}');
      buf.writeln('3-300,Laba Bersih,${_pl.netProfit.toStringAsFixed(0)}');
    } else if (_tab == 1) {
      buf.writeln('Kode Akun,Nama Akun,Nominal');
      buf.writeln('1-100,Kas & Bank,${_bs.cashAndBank.toStringAsFixed(0)}');
      buf.writeln('1-200,Piutang Kasbon,${_bs.receivables.toStringAsFixed(0)}');
      buf.writeln('1-300,Aset Stok,${_bs.inventoryValue.toStringAsFixed(0)}');
      buf.writeln('1-400,Refund Tertahan,${_bs.pendingRefund.toStringAsFixed(0)}');
      buf.writeln('3-100,Modal Disetor,${_bs.capitalAdded.toStringAsFixed(0)}');
      buf.writeln('3-200,Prive,-${_bs.priveWithdrawn.toStringAsFixed(0)}');
      buf.writeln('3-300,Laba Ditahan,${_bs.retainedEarnings.toStringAsFixed(0)}');
    } else {
      buf.writeln('Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Masuk,Keluar,Saldo');
      for (final r in _ledger.reversed) {
        final desc = r.description.replaceAll(',', ' ');
        buf.writeln('${df.format(r.date)},${r.refNo},${r.accountCode},${r.accountName},$desc,${r.cashIn.toStringAsFixed(0)},${r.cashOut.toStringAsFixed(0)},${r.runningBalance.toStringAsFixed(0)}');
      }
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) AppToast.showSuccess(context, 'CSV ${_tabs[_tab]} disalin (siap tempel ke Excel)');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final periodLabel = ref.watch(reportControllerProvider).activeFilterLabel;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Laporan Keuangan', style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text('Standar Akuntansi • $periodLabel', style: TextStyle(fontSize: 11, color: context.textSub)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _loading ? null : _copyAccountingCsv,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    backgroundColor: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('Salin CSV', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
                ),
                const SizedBox(width: 4),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final active = _tab == i;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? context.surfaceColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: active ? [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06), blurRadius: 6)] : null,
                        ),
                        child: Text(_tabs[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: active ? accent : context.textSub)),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _tab == 0
                          ? ProfitLossView(data: _pl)
                          : _tab == 1
                              ? BalanceSheetView(data: _bs)
                              : CashLedgerView(rows: _ledger),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
