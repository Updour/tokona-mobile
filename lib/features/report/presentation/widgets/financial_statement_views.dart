import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/presentation/widgets/tax_recap_sheet.dart';
export 'package:tokona/features/report/presentation/widgets/cash_ledger_view.dart';

class ProfitLossView extends StatelessWidget {
  final ProfitLossData data;
  final bool showTax;
  final double taxRatePct;
  final String taxLabel;

  const ProfitLossView({
    super.key,
    required this.data,
    this.showTax = false,
    this.taxRatePct = 0.5,
    this.taxLabel = 'PPh Final UMKM',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final netColor = data.netProfit >= 0 ? green : red;
    final estTax = showTax && data.netSales > 0 ? (data.netSales * taxRatePct / 100) : 0.0;
    final afterTax = data.netProfit - estTax;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark ? [const Color(0xFF102A28), const Color(0xFF132030)] : [const Color(0xFFECFDF5), Colors.white],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: netColor.withValues(alpha: isDark ? 0.35 : 0.25)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LABA BERSIH PERIODE INI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(CurrencyFormatter.format(data.netProfit), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: netColor, letterSpacing: -0.4)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: netColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99)),
                child: Text('Margin ${data.netMarginPct.toStringAsFixed(1)}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: netColor)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
          child: Column(
            children: [
              _coaRow(context, '4-100', 'Penjualan Kotor', CurrencyFormatter.format(data.grossSales), context.textMain),
              _coaRow(context, '4-200', 'Potongan / Diskon', '-${CurrencyFormatter.format(data.discountTotal)}', data.discountTotal > 0 ? red : context.textSub),
              if (data.roundingTotal.abs() >= 0.5)
                _coaRow(
                  context,
                  '4-250',
                  'Pembulatan',
                  '${data.roundingTotal > 0 ? '+' : ''}${CurrencyFormatter.format(data.roundingTotal)}',
                  data.roundingTotal > 0 ? green : red,
                ),
              _coaRow(context, '4-210', 'Void (Info)', CurrencyFormatter.format(data.voidTotal), context.textSub),
              Divider(height: 18, color: border),
              _coaRow(context, '4-000', 'Omset Bersih', CurrencyFormatter.format(data.netSales), context.textMain, bold: true),
              _coaRow(context, '5-100', 'Harga Pokok Penjualan (HPP)', '-${CurrencyFormatter.format(data.cogs)}', red),
              Divider(height: 18, color: border),
              _coaRow(context, '4-900', 'Laba Kotor (${data.grossMarginPct.toStringAsFixed(1)}%)', CurrencyFormatter.format(data.grossProfit), green, bold: true),
              if (data.coOrderProfit != 0)
                _coaRow(context, '4-300', 'Laba CO Order', '+${CurrencyFormatter.format(data.coOrderProfit)}', green),
              _coaRow(context, '6-100', 'Beban Operasional Toko', '-${CurrencyFormatter.format(data.operatingExpenses)}', data.operatingExpenses > 0 ? red : context.textSub),
              Divider(height: 18, color: border),
              _coaRow(context, '3-300', 'Laba Bersih', CurrencyFormatter.format(data.netProfit), netColor, bold: true),
              if (showTax) ...[
                Divider(height: 18, color: border),
                _coaRow(
                  context,
                  '2-100',
                  'Est. $taxLabel (${taxRatePct == taxRatePct.roundToDouble() ? taxRatePct.toInt() : taxRatePct}%)',
                  '-${CurrencyFormatter.format(estTax)}',
                  amber,
                ),
                _coaRow(context, '3-310', 'Laba Setelah Pajak', CurrencyFormatter.format(afterTax), afterTax >= 0 ? green : red, bold: true),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () => TaxRecapSheet.show(context, taxRatePct: taxRatePct, taxLabel: taxLabel),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Text('Rekap Pajak 12 Bulan >', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: amber)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class BalanceSheetView extends StatelessWidget {
  final BalanceSheetData data;
  final bool showHealthAlert;
  final double periodNetProfit;

  const BalanceSheetView({
    super.key,
    required this.data,
    this.showHealthAlert = false,
    this.periodNetProfit = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final blue = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final priveTooHigh = data.priveWithdrawn > 0 && data.priveWithdrawn > periodNetProfit && periodNetProfit >= 0;
    final healthColor = priveTooHigh ? amber : (data.retainedEarnings >= 0 ? green : red);
    final healthTitle = priveTooHigh
        ? 'Waspada: Prive Melebihi Laba Bersih'
        : (data.retainedEarnings >= 0 ? 'Kondisi Keuangan Sehat' : 'Perlu Evaluasi Modal & Biaya');
    final healthDesc = priveTooHigh
        ? 'Tarik modal (${CurrencyFormatter.format(data.priveWithdrawn)}) lebih besar dari laba bersih periode ini (${CurrencyFormatter.format(periodNetProfit)}).'
        : 'Rasio aset likuid (Kas + Piutang): ${data.totalAssets > 0 ? (((data.cashAndBank + data.receivables) / data.totalAssets) * 100).toStringAsFixed(0) : 0}% dari total aset.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHealthAlert) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: healthColor.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: healthColor.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(healthTitle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: healthColor)),
                const SizedBox(height: 2),
                Text(healthDesc, style: TextStyle(fontSize: 11, color: context.textSub)),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        _sectionCard(
          context,
          title: 'ASET (1-XXX)',
          total: CurrencyFormatter.format(data.totalAssets),
          accent: blue,
          border: border,
          children: [
            _coaRow(context, '1-100', 'Kas & Rekening Bank', CurrencyFormatter.format(data.cashAndBank), context.textMain),
            _coaRow(context, '1-200', 'Piutang Kasbon Pelanggan', CurrencyFormatter.format(data.receivables), context.textMain),
            _coaRow(context, '1-300', 'Persediaan / Aset Stok', CurrencyFormatter.format(data.inventoryValue), context.textMain),
            _coaRow(context, '1-400', 'Dana Refund Tertahan', CurrencyFormatter.format(data.pendingRefund), data.pendingRefund > 0 ? red : context.textSub),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: 'KEWAJIBAN (2-XXX)',
          total: CurrencyFormatter.format(data.paylaterPayables),
          accent: amber,
          border: border,
          children: [
            _coaRow(context, '2-200', 'Hutang PayLater / Dagang', CurrencyFormatter.format(data.paylaterPayables), data.paylaterPayables > 0 ? amber : context.textSub),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: 'MODAL & EKUITAS (3-XXX)',
          total: CurrencyFormatter.format(data.netCapital + data.retainedEarnings),
          accent: green,
          border: border,
          children: [
            _coaRow(context, '3-100', 'Modal Disetor', CurrencyFormatter.format(data.capitalAdded), context.textMain),
            _coaRow(context, '3-200', 'Prive / Tarik Modal', '-${CurrencyFormatter.format(data.priveWithdrawn)}', data.priveWithdrawn > 0 ? red : context.textSub),
            _coaRow(context, '3-300', 'Laba Ditahan / Selisih Aset', CurrencyFormatter.format(data.retainedEarnings), data.retainedEarnings >= 0 ? green : red, bold: true),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: green.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(10)),
          child: Text(
            'Persamaan Akuntansi: Aset = Kewajiban + Ekuitas (${CurrencyFormatter.format(data.totalAssets)})',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: green),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _sectionCard(BuildContext context, {required String title, required String total, required Color accent, required Color border, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
      child: Column(
        children: [
          Row(
            children: [
              Text(title, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.5)),
              const Spacer(),
              Text(total, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: context.textMain)),
            ],
          ),
          Divider(height: 18, color: border),
          ...children,
        ],
      ),
    );
  }
}

Widget _coaRow(BuildContext context, String code, String label, String value, Color valueColor, {bool bold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.5),
    child: Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(code, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: context.textSub.withValues(alpha: 0.8))),
        ),
        Expanded(
          child: Text(label, style: TextStyle(fontSize: bold ? 12.5 : 12, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: context.textMain)),
        ),
        Text(value, style: TextStyle(fontSize: bold ? 13 : 12, fontWeight: FontWeight.w800, color: valueColor)),
      ],
    ),
  );
}
