import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';

class PaymentBreakdownRow {
  final String method;
  final int txCount;
  final double totalAmount;

  const PaymentBreakdownRow({
    required this.method,
    required this.txCount,
    required this.totalAmount,
  });
}

class CashFlowSummary {
  final double cashInSales;
  final double cashInKasbon;
  final double cashOutPurchases;

  const CashFlowSummary({
    required this.cashInSales,
    required this.cashInKasbon,
    required this.cashOutPurchases,
  });

  double get totalIn => cashInSales + cashInKasbon;
  double get netCashFlow => totalIn - cashOutPurchases;
}

class ProductHealthRow {
  final String productId;
  final String productName;
  final double stockBase;
  final String baseUnit;
  final double costPrice;
  final double sellingPrice;

  const ProductHealthRow({
    required this.productId,
    required this.productName,
    required this.stockBase,
    required this.baseUnit,
    required this.costPrice,
    required this.sellingPrice,
  });

  double get marginPct => sellingPrice > 0 ? ((sellingPrice - costPrice) / sellingPrice) * 100 : 0.0;
}

class BatchAgingRow {
  final String productName;
  final String baseUnit;
  final double initialQty;
  final double remainingQty;
  final double unitCost;
  final DateTime receivedAt;

  const BatchAgingRow({
    required this.productName,
    required this.baseUnit,
    required this.initialQty,
    required this.remainingQty,
    required this.unitCost,
    required this.receivedAt,
  });

  double get soldQty => (initialQty - remainingQty).clamp(0.0, initialQty);
  int get ageDays => DateTime.now().difference(receivedAt).inDays.clamp(0, 9999);
  bool get isSoldOut => remainingQty <= 0.0001;
}

class ReportProDao {
  const ReportProDao();

  Future<List<PaymentBreakdownRow>> getPaymentMethodBreakdown(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final rows = await db.rawQuery('''
      SELECT COALESCE(NULLIF(TRIM(${DatabaseTables.columnSalePaymentMethod}), ''), 'Tunai') AS method,
             COUNT(${DatabaseTables.columnId}) AS tx_count,
             COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS total_amount
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      GROUP BY method
      ORDER BY total_amount DESC
    ''', [storeId, startDate.toIso8601String(), endDate.toIso8601String()]);

    return rows
        .map((r) => PaymentBreakdownRow(
              method: r['method']?.toString() ?? 'Tunai',
              txCount: (r['tx_count'] as num?)?.toInt() ?? 0,
              totalAmount: (r['total_amount'] as num?)?.toDouble() ?? 0.0,
            ))
        .toList();
  }

  Future<CashFlowSummary> getCashFlowSummary(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final sIso = startDate.toIso8601String();
    final eIso = endDate.toIso8601String();

    final paidSalesRes = await db.rawQuery('''
      SELECT COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS paid_sales
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND UPPER(${DatabaseTables.columnSalePaymentMethod}) NOT IN ('KASBON', 'KASBON_LUNAS')
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
    ''', [storeId, sIso, eIso]);

    double kasbonPaid = 0.0;
    try {
      final kbRes = await db.rawQuery('''
        SELECT COALESCE(SUM(amount), 0.0) AS paid_kb
        FROM customer_receivable_payments
        WHERE store_id = ? AND payment_date >= ? AND payment_date <= ?
      ''', [storeId, sIso, eIso]);
      kasbonPaid = (kbRes.first['paid_kb'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {}

    final outRes = await db.rawQuery('''
      SELECT COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount})), 0.0) AS cash_out
      FROM ${DatabaseTables.purchases}
      WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
        AND LOWER(${DatabaseTables.columnPurchaseStatus}) = 'received'
        AND LOWER(${DatabaseTables.columnPurchaseType}) != 'co_order'
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
    ''', [storeId, sIso, eIso]);

    double cashOutPurchases = (outRes.first['cash_out'] as num?)?.toDouble() ?? 0.0;
    try {
      final retRes = await db.rawQuery(
        "SELECT COALESCE(SUM(refund_amount), 0.0) AS ret_amt FROM ${DatabaseTables.purchaseReturns} WHERE store_id = ? AND status = 'refunded' AND COALESCE(refunded_at, created_at) >= ? AND COALESCE(refunded_at, created_at) <= ?",
        [storeId, sIso, eIso],
      );
      cashOutPurchases = (cashOutPurchases - ((retRes.first['ret_amt'] as num?)?.toDouble() ?? 0.0)).clamp(0.0, double.infinity);
    } catch (_) {}

    return CashFlowSummary(
      cashInSales: (paidSalesRes.first['paid_sales'] as num?)?.toDouble() ?? 0.0,
      cashInKasbon: kasbonPaid,
      cashOutPurchases: cashOutPurchases,
    );
  }

  Future<List<ProductHealthRow>> getThinMarginProducts(
    DatabaseExecutor db, {
    required String storeId,
    double maxMarginPct = 10.0,
    int limit = 15,
  }) async {
    final rows = await db.rawQuery('''
      SELECT id, name, stock_base, base_unit, base_cost_price, base_selling_price
      FROM ${DatabaseTables.products}
      WHERE ${DatabaseTables.columnProductStoreId} = ?
        AND base_selling_price > 0
        AND base_cost_price > 0
        AND ((base_selling_price - base_cost_price) / base_selling_price) * 100 <= ?
      ORDER BY ((base_selling_price - base_cost_price) / base_selling_price) ASC
      LIMIT ?
    ''', [storeId, maxMarginPct, limit]);

    return rows.map(_mapHealthRow).toList();
  }

  Future<List<ProductHealthRow>> getDeadStockProducts(
    DatabaseExecutor db, {
    required String storeId,
    int days = 30,
    int limit = 15,
  }) async {
    final cutoff = DateTime.now().subtract(Duration(days: days)).toIso8601String();
    final rows = await db.rawQuery('''
      SELECT p.id, p.name, p.stock_base, p.base_unit, p.base_cost_price, p.base_selling_price
      FROM ${DatabaseTables.products} p
      WHERE p.${DatabaseTables.columnProductStoreId} = ?
        AND p.stock_base > 0
        AND p.id NOT IN (
          SELECT DISTINCT si.product_id
          FROM ${DatabaseTables.saleItems} si
          INNER JOIN ${DatabaseTables.sales} s ON si.sale_id = s.id
          WHERE s.store_id = ? AND UPPER(s.status) NOT IN ('VOIDED', 'PENDING_TRANSFER') AND s.created_at >= ?
        )
      ORDER BY (p.stock_base * p.base_cost_price) DESC
      LIMIT ?
    ''', [storeId, storeId, cutoff, limit]);

    return rows.map(_mapHealthRow).toList();
  }

  Future<List<BatchAgingRow>> getBatchAgingHistory(
    DatabaseExecutor db, {
    required String storeId,
    int limit = 20,
  }) async {
    try {
      final rows = await db.rawQuery('''
        SELECT p.name, p.base_unit, b.qty_remaining, b.unit_cost, b.created_at,
               COALESCE(
                 (SELECT SUM(pi.quantity * COALESCE(pi.conversion_factor, 1.0))
                  FROM ${DatabaseTables.purchaseItems} pi
                  WHERE pi.purchase_id = b.purchase_id AND pi.product_id = b.product_id),
                 b.qty_remaining
               ) AS initial_qty
        FROM stock_batches b
        INNER JOIN ${DatabaseTables.products} p ON b.product_id = p.id
        WHERE b.store_id = ?
        ORDER BY b.created_at DESC
        LIMIT ?
      ''', [storeId, limit]);
      return rows
          .map((r) => BatchAgingRow(
                productName: r['name']?.toString() ?? 'Produk',
                baseUnit: r['base_unit']?.toString() ?? 'Pcs',
                initialQty: (r['initial_qty'] as num?)?.toDouble() ?? 0.0,
                remainingQty: (r['qty_remaining'] as num?)?.toDouble() ?? 0.0,
                unitCost: (r['unit_cost'] as num?)?.toDouble() ?? 0.0,
                receivedAt: DateTime.tryParse(r['created_at']?.toString() ?? '') ?? DateTime.now(),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  ProductHealthRow _mapHealthRow(Map<String, dynamic> r) => ProductHealthRow(
        productId: r['id']?.toString() ?? '',
        productName: r['name']?.toString() ?? 'Produk',
        stockBase: (r['stock_base'] as num?)?.toDouble() ?? 0.0,
        baseUnit: r['base_unit']?.toString() ?? 'Pcs',
        costPrice: (r['base_cost_price'] as num?)?.toDouble() ?? 0.0,
        sellingPrice: (r['base_selling_price'] as num?)?.toDouble() ?? 0.0,
      );
}
