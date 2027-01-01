import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/report/data/daos/paylater_settlement_reader.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class AccountingJournalDao {
  const AccountingJournalDao();

  static const _manualTable = 'accounting_manual_journals';
  static const _lockTable = 'accounting_period_locks';

  Future<void> ensureTables(DatabaseExecutor db) async {
    await db.execute('CREATE TABLE IF NOT EXISTS $_manualTable (id TEXT PRIMARY KEY, store_id TEXT NOT NULL, entry_date TEXT NOT NULL, ref_no TEXT NOT NULL, account_code TEXT NOT NULL, account_name TEXT NOT NULL, description TEXT NOT NULL, debit REAL NOT NULL DEFAULT 0.0, credit REAL NOT NULL DEFAULT 0.0, created_at TEXT NOT NULL)');
    await db.execute('CREATE TABLE IF NOT EXISTS $_lockTable (id TEXT PRIMARY KEY, store_id TEXT NOT NULL, period_key TEXT NOT NULL, locked_at TEXT NOT NULL, net_profit REAL NOT NULL DEFAULT 0.0, total_assets REAL NOT NULL DEFAULT 0.0, total_debit REAL NOT NULL DEFAULT 0.0, total_credit REAL NOT NULL DEFAULT 0.0, UNIQUE(store_id, period_key))');
  }

  Future<List<JournalEntry>> getJournalEntries(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await ensureTables(db);
    final sIso = startDate.toIso8601String();
    final eIso = endDate.toIso8601String();
    final entries = <JournalEntry>[];

    try {
      final sales = await db.rawQuery('''
        SELECT s.id, s.${DatabaseTables.columnSaleInvoiceNumber} AS ref, s.${DatabaseTables.columnSaleCustomerName} AS cname,
               s.${DatabaseTables.columnSaleTotalAmount} AS gross, s.${DatabaseTables.columnSaleDiscountAmount} AS disc,
               s.${DatabaseTables.columnSaleFinalAmount} AS net, s.${DatabaseTables.columnSalePaymentMethod} AS method,
               s.${DatabaseTables.columnCreatedAt} AS dt,
               COALESCE((SELECT SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice})
                         FROM ${DatabaseTables.saleItems} si WHERE si.${DatabaseTables.columnSaleItemSaleId} = s.id), 0.0) AS cogs
        FROM ${DatabaseTables.sales} s
        WHERE s.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND s.${DatabaseTables.columnCreatedAt} >= ? AND s.${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      for (final r in sales) {
        final net = (r['net'] as num?)?.toDouble() ?? 0;
        final disc = (r['disc'] as num?)?.toDouble() ?? 0;
        final gross = ((r['gross'] as num?)?.toDouble() ?? net) > 0 ? ((r['gross'] as num?)?.toDouble() ?? net) : net + disc;
        final cogs = (r['cogs'] as num?)?.toDouble() ?? 0;
        final method = (r['method']?.toString() ?? '').toUpperCase();
        final isKasbon = method == 'KASBON' || method == 'KASBON_LUNAS';
        final roundingDiff = (net + disc) - gross;
        final lines = <JournalLine>[
          JournalLine(
            accountCode: isKasbon ? '1-200' : '1-100',
            accountName: isKasbon ? 'Piutang Kasbon' : 'Kas & Bank',
            debit: net,
          ),
          if (disc > 0) JournalLine(accountCode: '4-200', accountName: 'Diskon Penjualan', debit: disc),
          if (roundingDiff <= -0.01) JournalLine(accountCode: '4-250', accountName: 'Pembulatan Penjualan', debit: roundingDiff.abs()),
          JournalLine(accountCode: '4-100', accountName: 'Penjualan', credit: gross),
          if (roundingDiff >= 0.01) JournalLine(accountCode: '4-250', accountName: 'Pembulatan Penjualan', credit: roundingDiff),
          if (cogs > 0) JournalLine(accountCode: '5-100', accountName: 'Harga Pokok Penjualan', debit: cogs),
          if (cogs > 0) JournalLine(accountCode: '1-300', accountName: 'Persediaan Stok', credit: cogs),
        ];
        final cname = r['cname']?.toString() ?? '';
        entries.add(JournalEntry(
          id: 'sale-${r['id']}',
          date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(),
          refNo: r['ref']?.toString() ?? 'INV',
          description: cname.isNotEmpty ? 'Penjualan ($cname)' : 'Penjualan Kasir',
          source: 'AUTO',
          lines: lines,
        ));
      }
    } catch (_) {}

    try {
      final purchases = await db.rawQuery('''
        SELECT ${DatabaseTables.columnId} AS id, ${DatabaseTables.columnPurchaseInvoiceNumber} AS ref,
               ${DatabaseTables.columnPurchaseSupplierName} AS sname, ${DatabaseTables.columnPurchasePaymentAccount} AS pay_acc,
               MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount}) AS amt,
               ${DatabaseTables.columnCreatedAt} AS dt
        FROM ${DatabaseTables.purchases}
        WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
          AND LOWER(${DatabaseTables.columnPurchaseStatus}) = 'received'
          AND LOWER(${DatabaseTables.columnPurchaseType}) != 'co_order'
          AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      for (final r in purchases) {
        final amt = (r['amt'] as num?)?.toDouble() ?? 0;
        if (amt <= 0) continue;
        final id = r['id']?.toString() ?? '';
        final ref = (r['ref']?.toString() ?? '').trim();
        final isPaylater = (r['pay_acc']?.toString() ?? '').toLowerCase().contains('paylater');
        entries.add(JournalEntry(
          id: 'po-$id',
          date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(),
          refNo: ref.isNotEmpty ? ref : (id.length > 6 ? 'PO-${id.substring(0, 6).toUpperCase()}' : 'PO-$id'),
          description: 'Pembelian ${r['sname'] ?? 'Supplier'}',
          source: 'AUTO',
          lines: [
            JournalLine(accountCode: '1-300', accountName: 'Persediaan Stok', debit: amt),
            JournalLine(accountCode: isPaylater ? '2-200' : '1-100', accountName: isPaylater ? 'Hutang PayLater / Dagang' : 'Kas & Bank', credit: amt),
          ],
        ));
      }
    } catch (_) {}

    try {
      final returns = await db.rawQuery(
        "SELECT id, invoice_number AS ref, supplier_name AS sname, refund_amount AS amt, COALESCE(deduct_stock, 1) AS ds, COALESCE(refunded_at, created_at) AS dt FROM ${DatabaseTables.purchaseReturns} WHERE store_id = ? AND status = 'refunded' AND COALESCE(refunded_at, created_at) >= ? AND COALESCE(refunded_at, created_at) <= ?",
        [storeId, sIso, eIso],
      );
      for (final r in returns) {
        final deduct = ((r['ds'] as num?)?.toInt() ?? 1) == 1;
        final e = _twoLineEntry('ret-${r['id']}', r['dt'], r['ref']?.toString() ?? 'RET', 'Refund Retur ${r['sname'] ?? 'Supplier'}', (r['amt'] as num?)?.toDouble() ?? 0, '1-100', 'Kas & Bank', deduct ? '1-300' : '4-350', deduct ? 'Persediaan Stok' : 'Retur & Potongan Pembelian');
        if (e != null) entries.add(e);
      }
    } catch (_) {}

    try {
      final exps = await db.rawQuery('SELECT id, title, amount, expense_date FROM store_expenses WHERE store_id = ? AND expense_date >= ? AND expense_date <= ?', [storeId, sIso, eIso]);
      for (final r in exps) {
        final e = _twoLineEntry('exp-${r['id']}', r['expense_date'], 'BIAYA', r['title']?.toString() ?? 'Beban Operasional', (r['amount'] as num?)?.toDouble() ?? 0, '6-100', 'Beban Operasional', '1-100', 'Kas & Bank');
        if (e != null) entries.add(e);
      }
    } catch (_) {}

    try {
      final caps = await db.rawQuery('SELECT id, ${DatabaseTables.columnCapitalType} AS t, ${DatabaseTables.columnCapitalAmount} AS amt, ${DatabaseTables.columnCapitalSource} AS src, ${DatabaseTables.columnCapitalDate} AS dt FROM ${DatabaseTables.storeCapitals} WHERE ${DatabaseTables.columnCapitalStoreId} = ? AND ${DatabaseTables.columnCapitalDate} >= ? AND ${DatabaseTables.columnCapitalDate} <= ?', [storeId, sIso, eIso]);
      for (final r in caps) {
        final isOut = (r['t']?.toString() ?? '').toUpperCase().contains('TARIK') || (r['t']?.toString() ?? '').toUpperCase().contains('PRIVE');
        final desc = r['src']?.toString().isNotEmpty == true ? r['src'].toString() : (isOut ? 'Tarik Modal / Prive' : 'Suntikan Modal');
        final e = _twoLineEntry('cap-${r['id']}', r['dt'], isOut ? 'PRIVE' : 'MODAL', desc, (r['amt'] as num?)?.toDouble() ?? 0, isOut ? '3-200' : '1-100', isOut ? 'Prive Pemilik' : 'Kas & Bank', isOut ? '1-100' : '3-100', isOut ? 'Kas & Bank' : 'Modal Disetor');
        if (e != null) entries.add(e);
      }
    } catch (_) {}

    try {
      final kbRes = await db.rawQuery('SELECT id, amount, payment_date FROM customer_receivable_payments WHERE store_id = ? AND payment_date >= ? AND payment_date <= ?', [storeId, sIso, eIso]);
      for (final r in kbRes) {
        final amt = (r['amount'] as num?)?.toDouble() ?? 0;
        if (amt <= 0) continue;
        entries.add(JournalEntry(
          id: 'kb-${r['id']}',
          date: DateTime.tryParse(r['payment_date']?.toString() ?? '') ?? DateTime.now(),
          refNo: 'KASBON',
          description: 'Pelunasan Piutang Kasbon',
          source: 'AUTO',
          lines: [
            JournalLine(accountCode: '1-100', accountName: 'Kas & Bank', debit: amt),
            JournalLine(accountCode: '1-200', accountName: 'Piutang Kasbon', credit: amt),
          ],
        ));
      }
    } catch (_) {}

    try {
      final coRes = await db.rawQuery("SELECT ${DatabaseTables.columnId} AS id, ${DatabaseTables.columnPurchaseCoProfit} AS prof, ${DatabaseTables.columnCreatedAt} AS dt FROM ${DatabaseTables.purchases} WHERE ${DatabaseTables.columnPurchaseStoreId} = ? AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled' AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order' AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?", [storeId, sIso, eIso]);
      for (final r in coRes) {
        final prof = (r['prof'] as num?)?.toDouble() ?? 0;
        if (prof <= 0) continue;
        entries.add(JournalEntry(
          id: 'co-${r['id']}',
          date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(),
          refNo: 'CO',
          description: 'Laba CO Order',
          source: 'AUTO',
          lines: [
            JournalLine(accountCode: '1-100', accountName: 'Kas & Bank', debit: prof),
            JournalLine(accountCode: '4-300', accountName: 'Laba CO Order', credit: prof),
          ],
        ));
      }
      final records = await PaylaterSettlementReader.loadRecords();
      for (final rec in records.values) {
        if (!rec.settledAt.isBefore(startDate) && !rec.settledAt.isAfter(endDate) && rec.amount > 0) {
          final e = _twoLineEntry('pl-${rec.key}', rec.settledAt.toIso8601String(), 'PL-${rec.key}', 'Pelunasan PayLater (${rec.accountName ?? "Kas/Bank"})', rec.amount, '2-200', 'Hutang PayLater / Dagang', '1-100', 'Kas & Bank');
          if (e != null) entries.add(e);
        }
      }
    } catch (_) {}

    try {
      final manual = await db.rawQuery('SELECT * FROM $_manualTable WHERE store_id = ? AND entry_date >= ? AND entry_date <= ? ORDER BY entry_date DESC', [storeId, sIso, eIso]);
      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final r in manual) {
        grouped.putIfAbsent('${r['ref_no']}|${r['entry_date']}', () => []).add(r);
      }
      grouped.forEach((key, rows) {
        final first = rows.first;
        entries.add(JournalEntry(
          id: 'imp-$key',
          date: DateTime.tryParse(first['entry_date']?.toString() ?? '') ?? DateTime.now(),
          refNo: first['ref_no']?.toString() ?? 'JRN',
          description: first['description']?.toString() ?? 'Jurnal Impor',
          source: 'IMPORT',
          lines: rows.map((r) => JournalLine(
            accountCode: r['account_code']?.toString() ?? '1-100',
            accountName: r['account_name']?.toString() ?? 'Akun',
            debit: (r['debit'] as num?)?.toDouble() ?? 0,
            credit: (r['credit'] as num?)?.toDouble() ?? 0,
          )).toList(),
        ));
      });
    } catch (_) {}

    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  List<TrialBalanceRow> buildTrialBalance(List<JournalEntry> entries) {
    final map = <String, TrialBalanceRow>{};
    for (final e in entries) {
      for (final l in e.lines) {
        final coa = ChartOfAccount.lookup(l.accountCode);
        final prev = map[l.accountCode];
        map[l.accountCode] = TrialBalanceRow(
          accountCode: l.accountCode,
          accountName: prev?.accountName ?? (l.accountName.isNotEmpty ? l.accountName : coa.name),
          category: coa.category,
          debitTotal: (prev?.debitTotal ?? 0) + l.debit,
          creditTotal: (prev?.creditTotal ?? 0) + l.credit,
        );
      }
    }
    final list = map.values.toList()..sort((a, b) => a.accountCode.compareTo(b.accountCode));
    return list;
  }

  JournalEntry? _twoLineEntry(String id, dynamic dt, String refNo, String desc, double amt, String dCode, String dName, String cCode, String cName) {
    if (amt <= 0) return null;
    return JournalEntry(
      id: id,
      date: DateTime.tryParse(dt?.toString() ?? '') ?? DateTime.now(),
      refNo: refNo,
      description: desc,
      source: 'AUTO',
      lines: [JournalLine(accountCode: dCode, accountName: dName, debit: amt), JournalLine(accountCode: cCode, accountName: cName, credit: amt)],
    );
  }

  Future<int> saveImportedJournals(DatabaseExecutor db, {required String storeId, required List<JournalEntry> entries}) async {
    await ensureTables(db);
    int count = 0;
    final nowIso = DateTime.now().toIso8601String();
    for (final e in entries) {
      for (int i = 0; i < e.lines.length; i++) {
        final l = e.lines[i];
        await db.insert(_manualTable, {
          'id': 'mj-${DateTime.now().microsecondsSinceEpoch}-$count-$i',
          'store_id': storeId,
          'entry_date': e.date.toIso8601String(),
          'ref_no': e.refNo,
          'account_code': l.accountCode,
          'account_name': l.accountName,
          'description': e.description,
          'debit': l.debit,
          'credit': l.credit,
          'created_at': nowIso,
        });
      }
      count++;
    }
    return count;
  }

  Future<List<AccountingPeriodLock>> getLockedPeriods(DatabaseExecutor db, {required String storeId}) async {
    await ensureTables(db);
    final rows = await db.query(_lockTable, where: 'store_id = ?', whereArgs: [storeId], orderBy: 'period_key DESC');
    return rows.map((r) => AccountingPeriodLock(id: '${r['id'] ?? ''}', storeId: '${r['store_id'] ?? ''}', periodKey: '${r['period_key'] ?? ''}', lockedAt: DateTime.tryParse('${r['locked_at'] ?? ''}') ?? DateTime.now(), netProfit: (r['net_profit'] as num?)?.toDouble() ?? 0, totalAssets: (r['total_assets'] as num?)?.toDouble() ?? 0, totalDebit: (r['total_debit'] as num?)?.toDouble() ?? 0, totalCredit: (r['total_credit'] as num?)?.toDouble() ?? 0)).toList();
  }

  Future<void> lockPeriod(DatabaseExecutor db, {required String storeId, required String periodKey, required double netProfit, required double totalAssets, required double totalDebit, required double totalCredit}) async {
    await ensureTables(db);
    await db.insert(_lockTable, {'id': 'lock-$storeId-$periodKey', 'store_id': storeId, 'period_key': periodKey, 'locked_at': DateTime.now().toIso8601String(), 'net_profit': netProfit, 'total_assets': totalAssets, 'total_debit': totalDebit, 'total_credit': totalCredit}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> unlockPeriod(DatabaseExecutor db, {required String id}) async {
    await ensureTables(db);
    await db.delete(_lockTable, where: 'id = ?', whereArgs: [id]);
  }
}
