import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/report_insights_dao.dart';
import 'package:tokona/features/report/domain/models/report_summary_model.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/report/presentation/widgets/financial_statement_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/store_expenses_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class ReportNetProfitStrip extends ConsumerStatefulWidget {
  final ReportSummaryModel summary;
  final String periodLabel;
  final DateTime startDate;
  final DateTime endDate;

  const ReportNetProfitStrip({
    super.key,
    required this.summary,
    required this.periodLabel,
    required this.startDate,
    required this.endDate,
  });

  @override
  ConsumerState<ReportNetProfitStrip> createState() => _ReportNetProfitStripState();
}

class _ReportNetProfitStripState extends ConsumerState<ReportNetProfitStrip> {
  ReportAuditSummary _audit = ReportAuditSummary.empty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ReportNetProfitStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startDate != widget.startDate ||
        oldWidget.endDate != widget.endDate ||
        oldWidget.summary.totalRevenue != widget.summary.totalRevenue ||
        oldWidget.summary.transactionCount != widget.summary.transactionCount) {
      _load();
    }
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final db = await AppDatabase.instance.database;
    final audit = await const ReportInsightsDao().getAuditSummary(
      db,
      storeId: storeId,
      startDate: widget.startDate,
      endDate: widget.endDate,
    );
    if (mounted) setState(() => _audit = audit);
  }

  String _buildSummaryText() {
    final storeName = ref.read(authProvider).currentStore?.name ?? 'Tokona';
    final s = widget.summary;
    final netProfit = s.grossProfit - _audit.operatingExpenses;
    return [
      'Ringkasan Laporan $storeName (${widget.periodLabel})',
      'Omset Bersih: ${CurrencyFormatter.format(s.totalRevenue)} (${s.transactionCount} nota)',
      'HPP Modal: ${CurrencyFormatter.format(s.totalCogs)}',
      'Laba Kotor: ${CurrencyFormatter.format(s.grossProfit)} (${s.profitMargin.toStringAsFixed(1)}%)',
      'Biaya Operasional: ${CurrencyFormatter.format(_audit.operatingExpenses)}',
      'Laba Bersih: ${CurrencyFormatter.format(netProfit)}',
      if (_audit.totalDiscount > 0) 'Total Diskon: ${CurrencyFormatter.format(_audit.totalDiscount)}',
      if (_audit.voidCount > 0) 'Nota Batal (Void): ${_audit.voidCount}x (${CurrencyFormatter.format(_audit.voidAmount)})',
      'Belanja Masuk: ${CurrencyFormatter.format(s.totalPurchaseSpend)}',
      'Aset Stok: ${CurrencyFormatter.format(s.totalStockValuation)}',
    ].join('\n');
  }

  Future<void> _shareSummary() async {
    final text = _buildSummaryText();
    final uri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) AppToast.showSuccess(context, 'Ringkasan laporan disalin ke clipboard');
    }
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(ClipboardData(text: _buildSummaryText()));
    if (mounted) AppToast.showSuccess(context, 'Ringkasan laporan disalin');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final border = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final netProfit = widget.summary.grossProfit - _audit.operatingExpenses;
    final netColor = netProfit >= 0 ? green : red;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: netColor, shape: BoxShape.circle)),
              const SizedBox(width: 7),
              Text(
                'LABA BERSIH & AUDIT',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
              ),
              const Spacer(),
              if (ref.watch(accountingSettingsProvider).enabled)
                InkWell(
                  onTap: () => FinancialStatementSheet.show(context),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.14 : 0.09),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: accent.withValues(alpha: 0.25), width: 0.7),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.account_balance_wallet_outlined, size: 13, color: accent),
                        const SizedBox(width: 4),
                        Text('Keuangan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                        const SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded, size: 14, color: accent),
                      ],
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: 'Opsi Laporan',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                icon: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: border, width: 0.7),
                  ),
                  child: Icon(Icons.more_horiz_rounded, size: 16, color: context.textSub),
                ),
                onSelected: (v) {
                  if (v == 'wa') _shareSummary();
                  if (v == 'copy') _copySummary();
                  if (v == 'expense') StoreExpensesSheet.show(context).then((_) => _load());
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'wa', child: Row(children: [Icon(Icons.chat_outlined, size: 16), SizedBox(width: 8), Text('Kirim ke WhatsApp', style: TextStyle(fontSize: 13))])),
                  PopupMenuItem(value: 'copy', child: Row(children: [Icon(Icons.copy_rounded, size: 16), SizedBox(width: 8), Text('Salin Ringkasan', style: TextStyle(fontSize: 13))])),
                  PopupMenuItem(value: 'expense', child: Row(children: [Icon(Icons.receipt_long_outlined, size: 16), SizedBox(width: 8), Text('Catat Biaya Toko', style: TextStyle(fontSize: 13))])),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _numCol(context, 'Laba Kotor', CurrencyFormatter.format(widget.summary.grossProfit), context.textMain)),
              Text('−', style: TextStyle(fontSize: 14, color: context.textSub, fontWeight: FontWeight.w700)),
              Expanded(
                child: InkWell(
                  onTap: () => StoreExpensesSheet.show(context).then((_) => _load()),
                  borderRadius: BorderRadius.circular(8),
                  child: _numCol(
                    context,
                    'Biaya Toko',
                    CurrencyFormatter.format(_audit.operatingExpenses),
                    _audit.operatingExpenses > 0 ? red : context.textSub,
                  ),
                ),
              ),
              Text('=', style: TextStyle(fontSize: 14, color: context.textSub, fontWeight: FontWeight.w700)),
              Expanded(child: _numCol(context, 'Laba Bersih', CurrencyFormatter.format(netProfit), netColor, bold: true)),
            ],
          ),
          const SizedBox(height: 11),
          Divider(height: 1, color: border),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _auditPill(
                  context,
                  'Diskon',
                  CurrencyFormatter.format(_audit.totalDiscount),
                  _audit.totalDiscount > 0 ? amber : context.textSub,
                  isDark,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _auditPill(
                  context,
                  'Pembulatan',
                  '${_audit.totalRounding > 0 ? '+' : ''}${CurrencyFormatter.format(_audit.totalRounding)}',
                  _audit.totalRounding == 0 ? context.textSub : (_audit.totalRounding > 0 ? green : red),
                  isDark,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _auditPill(
                  context,
                  'Void (${_audit.voidCount}x)',
                  CurrencyFormatter.format(_audit.voidAmount),
                  _audit.voidCount > 0 ? red : context.textSub,
                  isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numCol(BuildContext context, String label, String value, Color color, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontSize: bold ? 14 : 12.5, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      );

  Widget _auditPill(BuildContext context, String label, String value, Color color, bool isDark) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE2E8F0), width: 0.7),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      );
}
