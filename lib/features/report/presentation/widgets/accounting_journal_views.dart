import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class JournalListView extends StatelessWidget {
  final List<JournalEntry> entries;
  final VoidCallback onOpenImport;
  final VoidCallback? onAddManual;

  const JournalListView({super.key, required this.entries, required this.onOpenImport, this.onAddManual});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final df = DateFormat('dd MMM HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('${entries.length} entri', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textSub)),
            const Spacer(),
            if (onAddManual != null) ...[
              TextButton(onPressed: onAddManual, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), child: const Text('+ Jurnal', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
              const SizedBox(width: 6),
            ],
            TextButton(onPressed: onOpenImport, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), backgroundColor: accent.withValues(alpha: isDark ? 0.18 : 0.10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), child: Text('Impor CSV', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent))),
          ],
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          _emptyBox(context, 'Belum ada jurnal pada periode ini.')
        else
          ...entries.map((e) {
            final isImport = e.source == 'IMPORT';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isImport ? const Color(0xFF8B5CF6) : accent).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(isImport ? 'IMPOR' : 'AUTO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: isImport ? const Color(0xFFA78BFA) : accent)),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(e.description, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      Text(e.isBalanced ? 'Seimbang' : 'Selisih', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: e.isBalanced ? green : const Color(0xFFEF4444))),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text('${df.format(e.date)} • ${e.refNo}', style: TextStyle(fontSize: 10, color: context.textSub)),
                  Divider(height: 14, color: border),
                  ...e.lines.map((l) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(width: 40, child: Text(l.accountCode, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: context.textSub))),
                            Expanded(child: Text(l.accountName, style: TextStyle(fontSize: 11, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 4),
                            SizedBox(width: 72, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(l.debit > 0 ? CurrencyFormatter.format(l.debit) : '-', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: l.debit > 0 ? context.textMain : context.textSub)))),
                            const SizedBox(width: 4),
                            SizedBox(width: 72, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(l.credit > 0 ? CurrencyFormatter.format(l.credit) : '-', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: l.credit > 0 ? green : context.textSub)))),
                          ],
                        ),
                      )),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class TrialBalanceView extends StatelessWidget {
  final List<TrialBalanceRow> rows;

  const TrialBalanceView({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final totalDebit = rows.fold<double>(0, (s, r) => s + r.debitTotal);
    final totalCredit = rows.fold<double>(0, (s, r) => s + r.creditTotal);
    final balanced = (totalDebit - totalCredit).abs() < 0.5;
    final statusColor = balanced ? green : red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(balanced ? 'NERACA SALDO SEIMBANG' : 'TERDAPAT SELISIH', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: statusColor, letterSpacing: 0.5)),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('Debit ${CurrencyFormatter.format(totalDebit)} • Kredit ${CurrencyFormatter.format(totalCredit)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)),
                    ),
                  ],
                ),
              ),
              Text(balanced ? 'OK' : 'CEK', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: statusColor)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          _emptyBox(context, 'Belum ada data neraca saldo pada periode ini.')
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Akun', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub))),
                    SizedBox(width: 82, child: Text('Debit', textAlign: TextAlign.end, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub))),
                    SizedBox(width: 82, child: Text('Kredit', textAlign: TextAlign.end, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub))),
                  ],
                ),
                Divider(height: 14, color: border),
                ...rows.map((r) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.accountName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text('${r.accountCode} • ${r.category}', style: TextStyle(fontSize: 9.5, color: context.textSub)),
                              ],
                            ),
                          ),
                          SizedBox(width: 74, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(r.debitTotal > 0 ? CurrencyFormatter.format(r.debitTotal) : '-', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)))),
                          const SizedBox(width: 4),
                          SizedBox(width: 74, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(r.creditTotal > 0 ? CurrencyFormatter.format(r.creditTotal) : '-', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: green)))),
                        ],
                      ),
                    )),
                Divider(height: 16, color: border),
                Row(
                  children: [
                    Expanded(child: Text('TOTAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: context.textMain))),
                    SizedBox(width: 74, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(CurrencyFormatter.format(totalDebit), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: context.textMain)))),
                    const SizedBox(width: 4),
                    SizedBox(width: 74, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(CurrencyFormatter.format(totalCredit), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: green)))),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class PeriodLockView extends StatelessWidget {
  final String currentPeriodKey;
  final List<AccountingPeriodLock> locks;
  final VoidCallback onLockCurrent;
  final ValueChanged<String> onUnlock;

  const PeriodLockView({
    super.key,
    required this.currentPeriodKey,
    required this.locks,
    required this.onLockCurrent,
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final isCurrentLocked = locks.any((l) => l.periodKey == currentPeriodKey);
    final df = DateFormat('dd MMM yyyy HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tutup Buku Periode $currentPeriodKey', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
              const SizedBox(height: 4),
              Text(
                isCurrentLocked
                    ? 'Periode ini sudah dikunci sebagai arsip snapshot.'
                    : 'Simpan snapshot Laba Bersih, Total Aset, dan Neraca Saldo bulan ini.',
                style: TextStyle(fontSize: 11.5, color: context.textSub),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isCurrentLocked ? null : onLockCurrent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(isCurrentLocked ? 'Periode Sudah Terkunci' : 'Kunci Periode $currentPeriodKey', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('ARSIP TUTUP BUKU', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
        const SizedBox(height: 8),
        if (locks.isEmpty)
          _emptyBox(context, 'Belum ada periode yang dikunci.')
        else
          ...locks.map((l) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Periode ${l.periodKey}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain)),
                          const SizedBox(height: 2),
                          Text('Laba Bersih ${CurrencyFormatter.format(l.netProfit)} • Aset ${CurrencyFormatter.format(l.totalAssets)}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: green)),
                          Text('Dikunci ${df.format(l.lockedAt)}', style: TextStyle(fontSize: 10, color: context.textSub)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => onUnlock(l.id),
                      child: const Text('Buka', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.error)),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}

Widget _emptyBox(BuildContext context, String text) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13)),
      child: Text(text, style: TextStyle(fontSize: 11.5, color: context.textSub), textAlign: TextAlign.center),
    );
