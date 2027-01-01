import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/accounting_journal_dao.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/data/services/accounting_csv_service.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_ai_view.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_import_dialog.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_journal_views.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_manual_journal_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_reconcile_view.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_settings_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/financial_statement_views.dart';
import 'package:url_launcher/url_launcher.dart';

class FinancialStatementSheet extends ConsumerStatefulWidget {
  const FinancialStatementSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const FinancialStatementSheet(),
      );

  @override
  ConsumerState<FinancialStatementSheet> createState() => _FinancialStatementSheetState();
}

class _FinancialStatementSheetState extends ConsumerState<FinancialStatementSheet> {
  String _activeTab = 'pl';
  bool _loading = true;
  ProfitLossData _pl = ProfitLossData.empty;
  BalanceSheetData _bs = BalanceSheetData.empty;
  List<CashLedgerRow> _ledger = [];
  List<JournalEntry> _journals = [];
  List<TrialBalanceRow> _trialBalance = [];
  List<AccountingPeriodLock> _locks = [];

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
    const fDao = FinancialStatementDao();
    const jDao = AccountingJournalDao();
    final pl = await fDao.getProfitLoss(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final bs = await fDao.getBalanceSheet(db, storeId: storeId);
    final ledger = await fDao.getCashLedger(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final journals = await jDao.getJournalEntries(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final tb = jDao.buildTrialBalance(journals);
    final locks = await jDao.getLockedPeriods(db, storeId: storeId);
    if (!mounted) return;
    setState(() {
      _pl = pl;
      _bs = bs;
      _ledger = ledger;
      _journals = journals;
      _trialBalance = tb;
      _locks = locks;
      _loading = false;
    });
  }

  Future<void> _sharePacket() async {
    final storeName = ref.read(authProvider).currentStore?.name ?? 'Tokona';
    final period = ref.read(reportControllerProvider).activeFilterLabel;
    final cfg = ref.read(accountingSettingsProvider);
    final tax = cfg.showTax && _pl.netSales > 0 ? (_pl.netSales * cfg.taxRatePct / 100) : 0.0;
    final text = [
      'LAPORAN KEUANGAN $storeName ($period)',
      'Omset Bersih: ${CurrencyFormatter.format(_pl.netSales)}',
      'HPP: ${CurrencyFormatter.format(_pl.cogs)}',
      'Laba Kotor: ${CurrencyFormatter.format(_pl.grossProfit)}',
      'Beban Toko: ${CurrencyFormatter.format(_pl.operatingExpenses)}',
      'Laba Bersih: ${CurrencyFormatter.format(_pl.netProfit)}',
      if (cfg.showTax) 'Est. ${cfg.taxLabel} (${cfg.taxRatePct}%): ${CurrencyFormatter.format(tax)}',
      '---',
      'Total Aset: ${CurrencyFormatter.format(_bs.totalAssets)}',
      'Kas & Bank: ${CurrencyFormatter.format(_bs.cashAndBank)}',
      'Piutang Kasbon: ${CurrencyFormatter.format(_bs.receivables)}',
      'Aset Stok: ${CurrencyFormatter.format(_bs.inventoryValue)}',
      if (_bs.paylaterPayables > 0) 'Hutang PayLater: ${CurrencyFormatter.format(_bs.paylaterPayables)}',
      'Modal Disetor: ${CurrencyFormatter.format(_bs.capitalAdded)}',
      'Prive: ${CurrencyFormatter.format(_bs.priveWithdrawn)}',
    ].join('\n');
    final uri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) AppToast.showSuccess(context, 'Paket laporan disalin ke clipboard');
    }
  }

  Future<void> _copyCsv() async {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    String csv;
    if (_activeTab == 'pl') {
      csv = 'Kode Akun,Nama Akun,Nominal\n4-100,Penjualan Kotor,${_pl.grossSales.toStringAsFixed(0)}\n4-200,Diskon,-${_pl.discountTotal.toStringAsFixed(0)}\n${_pl.roundingTotal.abs() >= 0.5 ? '4-250,Pembulatan,${_pl.roundingTotal.toStringAsFixed(0)}\n' : ''}4-000,Omset Bersih,${_pl.netSales.toStringAsFixed(0)}\n5-100,HPP,-${_pl.cogs.toStringAsFixed(0)}\n4-900,Laba Kotor,${_pl.grossProfit.toStringAsFixed(0)}\n6-100,Beban Operasional,-${_pl.operatingExpenses.toStringAsFixed(0)}\n3-300,Laba Bersih,${_pl.netProfit.toStringAsFixed(0)}';
    } else if (_activeTab == 'bs') {
      csv = 'Kode Akun,Nama Akun,Nominal\n1-100,Kas & Bank,${_bs.cashAndBank.toStringAsFixed(0)}\n1-200,Piutang Kasbon,${_bs.receivables.toStringAsFixed(0)}\n1-300,Aset Stok,${_bs.inventoryValue.toStringAsFixed(0)}\n1-400,Refund Tertahan,${_bs.pendingRefund.toStringAsFixed(0)}\n2-200,Hutang PayLater,${_bs.paylaterPayables.toStringAsFixed(0)}\n3-100,Modal Disetor,${_bs.capitalAdded.toStringAsFixed(0)}\n3-200,Prive,-${_bs.priveWithdrawn.toStringAsFixed(0)}\n3-300,Laba Ditahan,${_bs.retainedEarnings.toStringAsFixed(0)}';
    } else if (_activeTab == 'ledger') {
      final buf = StringBuffer('Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Masuk,Keluar,Saldo\n');
      for (final r in _ledger.reversed) {
        buf.writeln('${df.format(r.date)},${r.refNo},${r.accountCode},${r.accountName},${r.description.replaceAll(',', ' ')},${r.cashIn.toStringAsFixed(0)},${r.cashOut.toStringAsFixed(0)},${r.runningBalance.toStringAsFixed(0)}');
      }
      csv = buf.toString();
    } else if (_activeTab == 'journal') {
      csv = AccountingCsvService.exportJournalCsv(_journals);
    } else {
      csv = AccountingCsvService.exportTrialBalanceCsv(_trialBalance);
    }
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) AppToast.showSuccess(context, 'CSV disalin (siap tempel ke Excel)');
  }

  Future<void> _saveJournals(List<JournalEntry> entries) async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final db = await AppDatabase.instance.database;
    final count = await const AccountingJournalDao().saveImportedJournals(db, storeId: storeId, entries: entries);
    await _load();
    if (mounted) AppToast.showSuccess(context, '$count jurnal berhasil disimpan');
  }

  Future<void> _lockCurrent() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final key = DateFormat('yyyy-MM').format(ref.read(reportControllerProvider).startDate);
    final totalDebit = _trialBalance.fold<double>(0, (s, r) => s + r.debitTotal);
    final totalCredit = _trialBalance.fold<double>(0, (s, r) => s + r.creditTotal);
    final db = await AppDatabase.instance.database;
    await const AccountingJournalDao().lockPeriod(db, storeId: storeId, periodKey: key, netProfit: _pl.netProfit, totalAssets: _bs.totalAssets, totalDebit: totalDebit, totalCredit: totalCredit);
    await _load();
    if (mounted) AppToast.showSuccess(context, 'Periode $key dikunci');
  }

  Future<void> _unlock(String id) async {
    final db = await AppDatabase.instance.database;
    await const AccountingJournalDao().unlockPeriod(db, id: id);
    await _load();
    if (mounted) AppToast.showSuccess(context, 'Kunci periode dibuka');
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(accountingSettingsProvider);
    final tabs = <(String, String)>[
      ('pl', 'Laba Rugi'),
      ('bs', 'Neraca'),
      ('ledger', 'Buku Kas'),
      if (cfg.showBankReconcile) ('reconcile', 'Rekonsiliasi'),
      if (cfg.showJournalTabs) ('journal', 'Jurnal'),
      if (cfg.showJournalTabs) ('tb', 'Neraca Saldo'),
      if (cfg.showPeriodLock) ('lock', 'Tutup Buku'),
      if (cfg.showAiAnalyst) ('ai', 'AI Analisa'),
    ];
    final currentKey = tabs.any((t) => t.$1 == _activeTab) ? _activeTab : 'pl';
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final rs = ref.watch(reportControllerProvider);
    final periodKey = DateFormat('yyyy-MM').format(rs.startDate);
    final storeName = ref.watch(authProvider).currentStore?.name ?? 'Tokona';
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: (MediaQuery.of(context).size.height - bottomInset) * 0.92),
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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Laporan Keuangan', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text(rs.activeFilterLabel, style: TextStyle(fontSize: 11, color: context.textSub)),
                  ]),
                ),
                IconButton(tooltip: 'Pengaturan Akuntansi', icon: Icon(Icons.tune_rounded, size: 19, color: context.textSub), onPressed: () => AccountingSettingsSheet.show(context)),
                IconButton(tooltip: 'Kirim Paket WA', icon: Icon(Icons.ios_share_rounded, size: 19, color: accent), onPressed: _loading ? null : _sharePacket),
                TextButton(
                  onPressed: _loading ? null : _copyCsv,
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), backgroundColor: accent.withValues(alpha: isDark ? 0.18 : 0.10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: Text('CSV', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
                ),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tabs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final active = currentKey == tabs[i].$1;
                  return GestureDetector(
                    onTap: () => setState(() => _activeTab = tabs[i].$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: active ? accent : border)),
                      child: Text(tabs[i].$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? accent : context.textSub)),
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
                      child: currentKey == 'pl'
                          ? ProfitLossView(data: _pl, showTax: cfg.showTax, taxRatePct: cfg.taxRatePct, taxLabel: cfg.taxLabel)
                          : currentKey == 'bs'
                              ? BalanceSheetView(data: _bs, showHealthAlert: cfg.showHealthAlert, periodNetProfit: _pl.netProfit)
                              : currentKey == 'ledger'
                                  ? CashLedgerView(rows: _ledger)
                                  : currentKey == 'reconcile'
                                      ? AccountingReconcileView(startDate: rs.startDate, endDate: rs.endDate)
                                      : currentKey == 'journal'
                                          ? JournalListView(
                                              entries: _journals,
                                              onOpenImport: () => AccountingImportDialog.show(context, onImport: _saveJournals),
                                              onAddManual: cfg.showManualJournal ? () => AccountingManualJournalSheet.show(context, onSave: (e) => _saveJournals([e])) : null,
                                            )
                                          : currentKey == 'tb'
                                              ? TrialBalanceView(rows: _trialBalance)
                                              : currentKey == 'ai'
                                                  ? AccountingAiView(
                                                      storeName: storeName,
                                                      periodLabel: rs.activeFilterLabel,
                                                      pl: _pl,
                                                      bs: _bs,
                                                      trialBalance: _trialBalance,
                                                      taxRatePct: cfg.taxRatePct,
                                                    )
                                                  : PeriodLockView(currentPeriodKey: periodKey, locks: _locks, onLockCurrent: _lockCurrent, onUnlock: _unlock),
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
