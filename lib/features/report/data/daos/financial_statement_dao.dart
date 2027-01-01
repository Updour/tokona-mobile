import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/report/data/daos/paylater_settlement_reader.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';
import 'package:tokona/features/report/domain/models/financial_statement_models.dart';

export 'package:tokona/features/report/domain/models/financial_statement_models.dart';

class FinancialStatementDao {
  const FinancialStatementDao();

  Future<ProfitLossData> getProfitLoss(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final sIso = startDate.toIso8601String();
    final eIso = endDate.toIso8601String();
    double grossSales = 0, discount = 0, voidTotal = 0, netSales = 0, cogs = 0, coProfit = 0, expenses = 0;

    try {
      final res = await db.rawQuery('''
        SELECT
          COALESCE(SUM(${DatabaseTables.columnSaleTotalAmount}), 0.0) AS gross_sales,
          COALESCE(SUM(${DatabaseTables.columnSaleDiscountAmount}), 0.0) AS disc,
          COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS net_sales
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      grossSales = (res.first['gross_sales'] as num?)?.toDouble() ?? 0;
      discount = (res.first['disc'] as num?)?.toDouble() ?? 0;
      netSales = (res.first['net_sales'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final vr = await db.rawQuery('''
        SELECT COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS v_total
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) = 'VOIDED'
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      voidTotal = (vr.first['v_total'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final cr = await db.rawQuery('''
        SELECT COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice}), 0.0) AS cogs
        FROM ${DatabaseTables.saleItems} si
        INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
        WHERE s.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND s.${DatabaseTables.columnCreatedAt} >= ?
          AND s.${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      cogs = (cr.first['cogs'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final cor = await db.rawQuery('''
        SELECT COALESCE(SUM(${DatabaseTables.columnPurchaseCoProfit}), 0.0) AS co_profit
        FROM ${DatabaseTables.purchases}
        WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
          AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled'
          AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order'
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      coProfit = (cor.first['co_profit'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      expenses = await const StoreExpenseDao().getTotalByPeriod(db, storeId: storeId, startDate: startDate, endDate: endDate);
    } catch (_) {}

    return ProfitLossData(
      grossSales: grossSales,
      discountTotal: discount,
      voidTotal: voidTotal,
      netSales: netSales,
      cogs: cogs,
      coOrderProfit: coProfit,
      operatingExpenses: expenses,
    );
  }

  Future<BalanceSheetData> getBalanceSheet(DatabaseExecutor db, {required String storeId}) async {
    double cash = 0, recv = 0, inv = 0, refund = 0, paylaterDebt = 0, capAdd = 0, prive = 0;

    try {
      final r = await db.rawQuery('SELECT COALESCE(SUM(${DatabaseTables.columnAccountCurrentBalance}), 0.0) AS v FROM ${DatabaseTables.paymentAccounts} WHERE ${DatabaseTables.columnAccountStoreId} = ? AND ${DatabaseTables.columnAccountIsActive} = 1', [storeId]);
      cash = (r.first['v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery('''
        SELECT COALESCE(SUM(final_amount - COALESCE((SELECT SUM(p.amount) FROM customer_receivable_payments p WHERE p.sale_id = s.id), 0.0)), 0.0) AS v
        FROM ${DatabaseTables.sales} s
        WHERE s.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s.${DatabaseTables.columnSalePaymentMethod}) = 'KASBON'
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
      ''', [storeId]);
      recv = ((r.first['v'] as num?)?.toDouble() ?? 0).clamp(0.0, double.infinity);
    } catch (_) {}

    try {
      final r = await db.rawQuery('SELECT COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnProductStockBase}) * ${DatabaseTables.columnProductBaseCostPrice}), 0.0) AS v FROM ${DatabaseTables.products} WHERE ${DatabaseTables.columnProductStoreId} = ?', [storeId]);
      inv = (r.first['v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery("SELECT COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount})), 0.0) AS v FROM ${DatabaseTables.purchases} WHERE ${DatabaseTables.columnPurchaseStoreId} = ? AND ${DatabaseTables.columnPurchaseRefundStatus} IN ('pending_refund', 'pending')", [storeId]);
      refund = (r.first['v'] as num?)?.toDouble() ?? 0;
      final rr = await db.rawQuery("SELECT COALESCE(SUM(refund_amount), 0.0) AS v FROM ${DatabaseTables.purchaseReturns} WHERE store_id = ? AND status IN ('requested', 'approved', 'shipped_back')", [storeId]);
      refund += (rr.first['v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery('''
        SELECT
          COALESCE(SUM(CASE WHEN UPPER(${DatabaseTables.columnCapitalType}) LIKE '%TARIK%' OR UPPER(${DatabaseTables.columnCapitalType}) LIKE '%PRIVE%' THEN 0.0 ELSE ${DatabaseTables.columnCapitalAmount} END), 0.0) AS add_v,
          COALESCE(SUM(CASE WHEN UPPER(${DatabaseTables.columnCapitalType}) LIKE '%TARIK%' OR UPPER(${DatabaseTables.columnCapitalType}) LIKE '%PRIVE%' THEN ${DatabaseTables.columnCapitalAmount} ELSE 0.0 END), 0.0) AS out_v
        FROM ${DatabaseTables.storeCapitals}
        WHERE ${DatabaseTables.columnCapitalStoreId} = ?
      ''', [storeId]);
      capAdd = (r.first['add_v'] as num?)?.toDouble() ?? 0;
      prive = (r.first['out_v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final records = await PaylaterSettlementReader.loadRecords();
      final settledKeys = records.keys.toSet();
      final plRows = await db.rawQuery(
        "SELECT substr(${DatabaseTables.columnCreatedAt}, 1, 7) AS ym, COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount})), 0.0) AS amt FROM ${DatabaseTables.purchases} WHERE ${DatabaseTables.columnPurchaseStoreId} = ? AND LOWER(COALESCE(${DatabaseTables.columnPurchasePaymentAccount}, '')) LIKE '%paylater%' AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled' GROUP BY ym",
        [storeId],
      );
      for (final row in plRows) {
        if (!settledKeys.contains(row['ym']?.toString() ?? '')) paylaterDebt += (row['amt'] as num?)?.toDouble() ?? 0;
      }
    } catch (_) {}

    return BalanceSheetData(
      cashAndBank: cash,
      receivables: recv,
      inventoryValue: inv,
      pendingRefund: refund,
      paylaterPayables: paylaterDebt,
      capitalAdded: capAdd,
      priveWithdrawn: prive,
    );
  }

  Future<List<CashLedgerRow>> getCashLedger(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final sIso = startDate.toIso8601String();
    final eIso = endDate.toIso8601String();
    final rows = <CashLedgerRow>[];

    try {
      final sales = await db.rawQuery('''
        SELECT ${DatabaseTables.columnSaleInvoiceNumber} AS ref, ${DatabaseTables.columnSaleCustomerName} AS cname,
               ${DatabaseTables.columnSaleFinalAmount} AS amt, ${DatabaseTables.columnCreatedAt} AS dt
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND UPPER(${DatabaseTables.columnSalePaymentMethod}) NOT IN ('KASBON', 'KASBON_LUNAS')
          AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      for (final r in sales) {
        rows.add(CashLedgerRow(date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(), refNo: r['ref']?.toString() ?? '-', accountCode: '4-100', accountName: 'Penjualan', description: r['cname']?.toString().isNotEmpty == true ? 'Penjualan (${r['cname']})' : 'Penjualan Kasir', cashIn: (r['amt'] as num?)?.toDouble() ?? 0, cashOut: 0));
      }
    } catch (_) {}

    try {
      final purchases = await db.rawQuery('''
        SELECT ${DatabaseTables.columnId} AS id, ${DatabaseTables.columnPurchaseInvoiceNumber} AS ref,
               ${DatabaseTables.columnPurchaseSupplierName} AS sname,
               MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount}) AS amt,
               ${DatabaseTables.columnCreatedAt} AS dt
        FROM ${DatabaseTables.purchases}
        WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
          AND LOWER(${DatabaseTables.columnPurchaseStatus}) = 'received'
          AND LOWER(${DatabaseTables.columnPurchaseType}) != 'co_order'
          AND LOWER(COALESCE(${DatabaseTables.columnPurchasePaymentAccount}, '')) NOT LIKE '%paylater%'
          AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      for (final r in purchases) {
        final id = r['id']?.toString() ?? '';
        final ref = (r['ref']?.toString() ?? '').trim();
        rows.add(CashLedgerRow(date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(), refNo: ref.isNotEmpty ? ref : (id.length > 8 ? 'PO-${id.substring(0, 6).toUpperCase()}' : 'PO-$id'), accountCode: '5-100', accountName: 'Kulakan', description: 'Kulakan ${r['sname'] ?? 'Supplier'}', cashIn: 0, cashOut: (r['amt'] as num?)?.toDouble() ?? 0));
      }
    } catch (_) {}

    try {
      final returns = await db.rawQuery('''
        SELECT invoice_number AS ref, supplier_name AS sname, refund_amount AS amt, COALESCE(refunded_at, created_at) AS dt
        FROM ${DatabaseTables.purchaseReturns}
        WHERE store_id = ? AND status = 'refunded' AND COALESCE(refunded_at, created_at) >= ? AND COALESCE(refunded_at, created_at) <= ?
      ''', [storeId, sIso, eIso]);
      for (final r in returns) {
        rows.add(CashLedgerRow(date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(), refNo: r['ref']?.toString() ?? 'RET', accountCode: '1-300', accountName: 'Retur Belanja', description: 'Refund ${r['sname'] ?? 'Supplier'}', cashIn: (r['amt'] as num?)?.toDouble() ?? 0, cashOut: 0));
      }
    } catch (_) {}

    try {
      final exps = await db.rawQuery('SELECT id, title, amount, expense_date FROM store_expenses WHERE store_id = ? AND expense_date >= ? AND expense_date <= ?', [storeId, sIso, eIso]);
      for (final r in exps) {
        rows.add(CashLedgerRow(date: DateTime.tryParse(r['expense_date']?.toString() ?? '') ?? DateTime.now(), refNo: 'BIAYA', accountCode: '6-100', accountName: 'Beban Usaha', description: r['title']?.toString() ?? 'Biaya Operasional', cashIn: 0, cashOut: (r['amount'] as num?)?.toDouble() ?? 0));
      }
    } catch (_) {}

    try {
      final caps = await db.rawQuery('SELECT ${DatabaseTables.columnCapitalType} AS t, ${DatabaseTables.columnCapitalAmount} AS amt, ${DatabaseTables.columnCapitalSource} AS src, ${DatabaseTables.columnCapitalDate} AS dt FROM ${DatabaseTables.storeCapitals} WHERE ${DatabaseTables.columnCapitalStoreId} = ? AND ${DatabaseTables.columnCapitalDate} >= ? AND ${DatabaseTables.columnCapitalDate} <= ?', [storeId, sIso, eIso]);
      for (final r in caps) {
        final type = (r['t']?.toString() ?? '').toUpperCase();
        final isOut = type.contains('TARIK') || type.contains('PRIVE');
        final amt = (r['amt'] as num?)?.toDouble() ?? 0;
        rows.add(CashLedgerRow(
          date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(),
          refNo: isOut ? 'PRIVE' : 'MODAL',
          accountCode: isOut ? '3-200' : '3-100',
          accountName: isOut ? 'Prive' : 'Modal Disetor',
          description: r['src']?.toString().isNotEmpty == true ? r['src'].toString() : (isOut ? 'Tarik Modal / Prive' : 'Tambah Modal'),
          cashIn: isOut ? 0 : amt,
          cashOut: isOut ? amt : 0,
        ));
      }
    } catch (_) {}

    try {
      final kbRes = await db.rawQuery('SELECT id, amount, payment_date FROM customer_receivable_payments WHERE store_id = ? AND payment_date >= ? AND payment_date <= ?', [storeId, sIso, eIso]);
      for (final r in kbRes) {
        final amt = (r['amount'] as num?)?.toDouble() ?? 0;
        if (amt <= 0) continue;
        rows.add(CashLedgerRow(
          date: DateTime.tryParse(r['payment_date']?.toString() ?? '') ?? DateTime.now(),
          refNo: 'KASBON',
          accountCode: '1-200',
          accountName: 'Pelunasan Kasbon',
          description: 'Pelunasan Piutang Kasbon',
          cashIn: amt,
          cashOut: 0,
        ));
      }
    } catch (_) {}

    try {
      final coRes = await db.rawQuery("SELECT ${DatabaseTables.columnId} AS id, ${DatabaseTables.columnPurchaseCoProfit} AS prof, ${DatabaseTables.columnCreatedAt} AS dt FROM ${DatabaseTables.purchases} WHERE ${DatabaseTables.columnPurchaseStoreId} = ? AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled' AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order' AND ${DatabaseTables.columnCreatedAt} >= ? AND ${DatabaseTables.columnCreatedAt} <= ?", [storeId, sIso, eIso]);
      for (final r in coRes) {
        final prof = (r['prof'] as num?)?.toDouble() ?? 0;
        if (prof <= 0) continue;
        rows.add(CashLedgerRow(
          date: DateTime.tryParse(r['dt']?.toString() ?? '') ?? DateTime.now(),
          refNo: 'CO',
          accountCode: '4-300',
          accountName: 'Laba CO Order',
          description: 'Laba CO Order',
          cashIn: prof,
          cashOut: 0,
        ));
      }
    } catch (_) {}

    try {
      final records = await PaylaterSettlementReader.loadRecords();
      for (final rec in records.values) {
        if (!rec.settledAt.isBefore(startDate) && !rec.settledAt.isAfter(endDate) && rec.amount > 0) {
          rows.add(CashLedgerRow(date: rec.settledAt, refNo: 'PL-${rec.key}', accountCode: '2-200', accountName: 'Pelunasan PayLater', description: 'Pelunasan PayLater (${rec.accountName ?? "Kas/Bank"})', cashIn: 0, cashOut: rec.amount));
        }
      }
    } catch (_) {}

    rows.sort((a, b) => a.date.compareTo(b.date));
    double bal = 0;
    for (final row in rows) {
      bal += row.cashIn - row.cashOut;
      row.runningBalance = bal;
    }
    return rows.reversed.toList();
  }
}
