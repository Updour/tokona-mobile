import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/accounting_journal_dao.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/data/services/accounting_ai_service.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class ReportAiExecutiveSheet extends ConsumerStatefulWidget {
  const ReportAiExecutiveSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const ReportAiExecutiveSheet(),
      );

  @override
  ConsumerState<ReportAiExecutiveSheet> createState() => _ReportAiExecutiveSheetState();
}

class _ReportAiExecutiveSheetState extends ConsumerState<ReportAiExecutiveSheet> {
  bool _loading = true;
  bool _aiLoading = false;
  ProfitLossData _pl = ProfitLossData.empty;
  BalanceSheetData _bs = BalanceSheetData.empty;
  List<AccountingAnomaly> _anomalies = [];
  String? _aiSummary;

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
    final pl = await const FinancialStatementDao().getProfitLoss(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final bs = await const FinancialStatementDao().getBalanceSheet(db, storeId: storeId);
    final j = await const AccountingJournalDao().getJournalEntries(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    final tb = const AccountingJournalDao().buildTrialBalance(j);
    final anom = AccountingAiService.detectAnomalies(pl: pl, bs: bs, trialBalance: tb);
    if (!mounted) return;
    setState(() {
      _pl = pl;
      _bs = bs;
      _anomalies = anom;
      _loading = false;
    });
  }

  int _computeScore() {
    int score = 100;
    for (final a in _anomalies) {
      score -= a.isCritical ? 25 : 10;
    }
    if (_pl.netSales > 0 && _pl.netMarginPct < 10) score -= 10;
    if (_pl.netProfit > 0) score = (score + 5).clamp(0, 100);
    return score.clamp(0, 100);
  }

  Future<void> _runGemini() async {
    setState(() => _aiLoading = true);
    final storeName = ref.read(authProvider).currentStore?.name ?? 'Tokona';
    final period = ref.read(reportControllerProvider).activeFilterLabel;
    final taxRate = ref.read(accountingSettingsProvider).taxRatePct;
    final res = await AccountingAiService.askAi(
      question: 'Buat analisa eksekutif singkat dalam 3 bagian: Kelebihan, Perlu Perbaikan, dan 1 Langkah Besok.',
      storeName: storeName,
      periodLabel: period,
      pl: _pl,
      bs: _bs,
      taxRatePct: taxRate,
      anomalies: _anomalies,
    );
    if (!mounted) return;
    setState(() {
      _aiSummary = res;
      _aiLoading = false;
    });
  }

  Future<void> _shareWa() async {
    final storeName = ref.read(authProvider).currentStore?.name ?? 'Tokona';
    final period = ref.read(reportControllerProvider).activeFilterLabel;
    final score = _computeScore();
    final text = [
      'ANALISA AI $storeName ($period)',
      'Skor Kesehatan: $score/100',
      'Omset Bersih: ${CurrencyFormatter.format(_pl.netSales)}',
      'HPP: ${CurrencyFormatter.format(_pl.cogs)}',
      'Laba Bersih: ${CurrencyFormatter.format(_pl.netProfit)} (${_pl.netMarginPct.toStringAsFixed(1)}%)',
      'Kas & Bank: ${CurrencyFormatter.format(_bs.cashAndBank)}',
      if (_anomalies.isNotEmpty) 'Temuan: ${_anomalies.map((a) => a.title).join(', ')}',
      if (_aiSummary != null) '\nSaran AI:\n$_aiSummary',
    ].join('\n');
    final uri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) AppToast.showSuccess(context, 'Analisa disalin ke clipboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final score = _computeScore();
    final scoreColor = score >= 80 ? green : (score >= 55 ? amber : red);
    final statusLabel = score >= 80 ? 'Sehat' : (score >= 55 ? 'Waspada' : 'Perlu Tindakan');
    final period = ref.watch(reportControllerProvider).activeFilterLabel;
    final taxCfg = ref.watch(accountingSettingsProvider);
    final estTax = taxCfg.showTax && _pl.netSales > 0 ? (_pl.netSales * taxCfg.taxRatePct / 100) : 0.0;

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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Analisa Laporan AI', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text('Ringkasan eksekutif • $period', style: TextStyle(fontSize: 11, color: context.textSub)),
                  ]),
                ),
                IconButton(tooltip: 'Kirim WA', onPressed: _loading ? null : _shareWa, icon: Icon(Icons.ios_share_rounded, size: 19, color: accent)),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark ? [const Color(0xFF13222F), const Color(0xFF0F2625)] : [const Color(0xFFF0FDFA), Colors.white],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: scoreColor.withValues(alpha: 0.32)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('SKOR KESEHATAN TOKO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
                                    const SizedBox(height: 4),
                                    Text('$score / 100', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: scoreColor, letterSpacing: -0.6)),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: LinearProgressIndicator(value: score / 100, minHeight: 7, color: scoreColor, backgroundColor: scoreColor.withValues(alpha: 0.16)),
                                    ),
                                  ]),
                                ),
                                const SizedBox(width: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(color: scoreColor.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
                                  child: Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: scoreColor)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
                            child: Column(
                              children: [
                                _tableRow(context, 'Omset Bersih', CurrencyFormatter.format(_pl.netSales), context.textMain),
                                _tableRow(context, 'HPP Modal', CurrencyFormatter.format(_pl.cogs), context.textSub),
                                _tableRow(context, 'Beban Toko', CurrencyFormatter.format(_pl.operatingExpenses), _pl.operatingExpenses > 0 ? red : context.textSub),
                                Divider(height: 14, color: border),
                                _tableRow(context, 'Laba Bersih (${_pl.netMarginPct.toStringAsFixed(1)}%)', CurrencyFormatter.format(_pl.netProfit), _pl.netProfit >= 0 ? green : red, bold: true),
                                if (taxCfg.showTax) _tableRow(context, 'Est. ${taxCfg.taxLabel}', CurrencyFormatter.format(estTax), amber),
                                Divider(height: 14, color: border),
                                _tableRow(context, 'Kas & Bank', CurrencyFormatter.format(_bs.cashAndBank), accent),
                                _tableRow(context, 'Piutang Kasbon', CurrencyFormatter.format(_bs.receivables), context.textMain),
                                _tableRow(context, 'Aset Stok', CurrencyFormatter.format(_bs.inventoryValue), context.textMain),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_anomalies.isNotEmpty) ...[
                            Text('TEMUAN PRIORITAS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
                            const SizedBox(height: 7),
                            ..._anomalies.map((a) {
                              final c = a.isCritical ? red : amber;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 7),
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(color: c.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: 0.30))),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(a.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)),
                                  const SizedBox(height: 2),
                                  Text(a.detail, style: TextStyle(fontSize: 11, color: context.textSub)),
                                ]),
                              );
                            }),
                          ],
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _aiLoading ? null : _runGemini,
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              child: Text(_aiLoading ? 'Menganalisa...' : (_aiSummary == null ? 'Buat Saran Strategis' : 'Perbarui Analisa'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ),
                          if (_aiSummary != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: accent.withValues(alpha: 0.30))),
                              child: Text(_aiSummary!, style: TextStyle(fontSize: 12, color: context.textMain, height: 1.45)),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableRow(BuildContext context, String label, String value, Color color, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: bold ? 12.5 : 11.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: context.textSub)),
            Text(value, style: TextStyle(fontSize: bold ? 13.5 : 12, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      );
}
