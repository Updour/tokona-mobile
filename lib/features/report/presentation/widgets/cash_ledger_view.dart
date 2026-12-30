import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';

class CashLedgerView extends StatelessWidget {
  final List<CashLedgerRow> rows;

  const CashLedgerView({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14)),
        child: Text('Belum ada mutasi kas pada periode ini.', style: TextStyle(fontSize: 12, color: context.textSub), textAlign: TextAlign.center),
      );
    }
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final df = DateFormat('dd MMM HH:mm');

    return Column(
      children: rows.map((r) {
        final isIn = r.cashIn > 0;
        final amountColor = isIn ? green : red;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(color: amountColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(5)),
                          child: Text(r.accountCode, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: amountColor)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(r.description, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text('${df.format(r.date)} • ${r.refNo}', style: TextStyle(fontSize: 10, color: context.textSub)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${isIn ? '+' : '-'}${CurrencyFormatter.format(isIn ? r.cashIn : r.cashOut)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: amountColor)),
                  Text('Saldo ${CurrencyFormatter.format(r.runningBalance)}', style: TextStyle(fontSize: 9.5, color: context.textSub)),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
