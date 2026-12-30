import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';

class AccountingReconcileView extends ConsumerStatefulWidget {
  final DateTime startDate;
  final DateTime endDate;

  const AccountingReconcileView({super.key, required this.startDate, required this.endDate});

  @override
  ConsumerState<AccountingReconcileView> createState() => _AccountingReconcileViewState();
}

class _AccountingReconcileViewState extends ConsumerState<AccountingReconcileView> {
  bool _loading = true;
  double _matchedTotal = 0;
  int _matchedCount = 0;
  List<Map<String, dynamic>> _pending = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final db = await AppDatabase.instance.database;
    final sIso = widget.startDate.toIso8601String();
    final eIso = widget.endDate.toIso8601String();
    double matched = 0;
    int mCount = 0;
    List<Map<String, dynamic>> pend = [];

    try {
      final mr = await db.rawQuery('''
        SELECT COUNT(${DatabaseTables.columnId}) AS c, COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS s
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND UPPER(${DatabaseTables.columnSalePaymentMethod}) NOT IN ('KASBON', 'KASBON_LUNAS', 'KAS TUNAI', 'TUNAI')
          AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      mCount = (mr.first['c'] as num?)?.toInt() ?? 0;
      matched = (mr.first['s'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      pend = await db.rawQuery('''
        SELECT ${DatabaseTables.columnSaleInvoiceNumber} AS inv, ${DatabaseTables.columnSaleCustomerName} AS cname,
               ${DatabaseTables.columnSalePaymentMethod} AS method, ${DatabaseTables.columnSaleFinalAmount} AS amt,
               ${DatabaseTables.columnCreatedAt} AS dt
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) = 'PENDING_TRANSFER'
        ORDER BY ${DatabaseTables.columnCreatedAt} DESC
        LIMIT 30
      ''', [storeId]);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _matchedTotal = matched;
      _matchedCount = mCount;
      _pending = pend;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final pendingTotal = _pending.fold<double>(0, (s, r) => s + ((r['amt'] as num?)?.toDouble() ?? 0));
    final df = DateFormat('dd MMM HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _statBox(context, 'Cocok / Lunas Bank', '$_matchedCount nota', CurrencyFormatter.format(_matchedTotal), green, isDark),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statBox(context, 'Menunggu Notif', '${_pending.length} nota', CurrencyFormatter.format(pendingTotal), _pending.isEmpty ? green : amber, isDark),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text('TRANSFER MENUNGGU REKONSILIASI', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
        const SizedBox(height: 8),
        if (_pending.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: green.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(13)),
            child: Text('Semua transaksi transfer sudah cocok dan lunas.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: green), textAlign: TextAlign.center),
          )
        else
          ..._pending.map((r) {
            final dt = DateTime.tryParse('${r['dt'] ?? ''}') ?? DateTime.now();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r['inv'] ?? '-'} • ${r['cname'] ?? 'Umum'}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('${r['method'] ?? 'Transfer'} • ${df.format(dt)}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                      ],
                    ),
                  ),
                  Text(CurrencyFormatter.format((r['amt'] as num?)?.toDouble() ?? 0), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: amber)),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _statBox(BuildContext context, String label, String sub, String value, Color color, bool isDark) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.30))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: context.textSub)),
            const SizedBox(height: 3),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color))),
            Text(sub, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSub)),
          ],
        ),
      );
}
