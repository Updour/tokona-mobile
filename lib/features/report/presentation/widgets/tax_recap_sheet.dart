import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';

class TaxRecapSheet extends ConsumerStatefulWidget {
  final double taxRatePct;
  final String taxLabel;

  const TaxRecapSheet({super.key, required this.taxRatePct, required this.taxLabel});

  static Future<void> show(BuildContext context, {required double taxRatePct, required String taxLabel}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaxRecapSheet(taxRatePct: taxRatePct, taxLabel: taxLabel),
    );
  }

  @override
  ConsumerState<TaxRecapSheet> createState() => _TaxRecapSheetState();
}

class _TaxRecapSheetState extends ConsumerState<TaxRecapSheet> {
  int _year = DateTime.now().year;
  bool _loading = true;
  Map<int, double> _monthlyOmset = {};

  static const _months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT CAST(substr(${DatabaseTables.columnCreatedAt}, 6, 2) AS INTEGER) AS m,
             COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS rev
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND substr(${DatabaseTables.columnCreatedAt}, 1, 4) = ?
      GROUP BY m
    ''', [storeId, '$_year']);
    final map = <int, double>{};
    for (final r in rows) {
      final m = (r['m'] as num?)?.toInt();
      if (m != null) map[m] = (r['rev'] as num?)?.toDouble() ?? 0.0;
    }
    if (!mounted) return;
    setState(() { _monthlyOmset = map; _loading = false; });
  }

  Future<void> _copyRecap() async {
    final buf = StringBuffer('REKAP ${widget.taxLabel.toUpperCase()} TAHUN $_year (${widget.taxRatePct}%)\n');
    double totalOmset = 0, totalTax = 0;
    for (int i = 1; i <= 12; i++) {
      final omset = _monthlyOmset[i] ?? 0;
      final tax = omset * widget.taxRatePct / 100;
      totalOmset += omset;
      totalTax += tax;
      buf.writeln('${_months[i - 1]}: Omset ${CurrencyFormatter.format(omset)} | Pajak ${CurrencyFormatter.format(tax)}');
    }
    buf.writeln('TOTAL $_year: Omset ${CurrencyFormatter.format(totalOmset)} | Total Pajak ${CurrencyFormatter.format(totalTax)}');
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) AppToast.showSuccess(context, 'Rekap pajak $_year disalin');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    final totalOmset = _monthlyOmset.values.fold<double>(0, (s, v) => s + v);
    final totalTax = totalOmset * widget.taxRatePct / 100;

    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ModernSheetHeader(
              title: 'Rekap ${widget.taxLabel} 12 Bulan',
              subtitle: 'Tarif ${widget.taxRatePct}% dari omset bersih bulanan',
              icon: Icons.calculate_outlined,
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  IconButton(onPressed: () { _year--; _load(); }, icon: const Icon(Icons.chevron_left_rounded)),
                  Text('Tahun $_year', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain)),
                  IconButton(onPressed: () { _year++; _load(); }, icon: const Icon(Icons.chevron_right_rounded)),
                ]),
                TextButton.icon(onPressed: _copyRecap, icon: Icon(Icons.copy_rounded, size: 15, color: accent), label: Text('Salin', style: TextStyle(color: accent, fontWeight: FontWeight.w700))),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: amber.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: amber.withValues(alpha: 0.3))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Total Omset $_year', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                    Text(CurrencyFormatter.format(totalOmset), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain)),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('Total Pajak Terutang', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                    Text(CurrencyFormatter.format(totalTax), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: amber)),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: 12,
                      itemBuilder: (_, idx) {
                        final omset = _monthlyOmset[idx + 1] ?? 0;
                        final tax = omset * widget.taxRatePct / 100;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(11), border: Border.all(color: border)),
                          child: Row(
                            children: [
                              Expanded(child: Text(_months[idx], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain))),
                              Text(CurrencyFormatter.format(omset), style: TextStyle(fontSize: 11.5, color: context.textSub)),
                              const SizedBox(width: 12),
                              Text(CurrencyFormatter.format(tax), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: tax > 0 ? amber : context.textSub)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
