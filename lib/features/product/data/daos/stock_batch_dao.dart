import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/utils/id_generator.dart';
import 'package:tokona/features/product/data/schemas/stock_batch_schema.dart';

class StockBatchConsumeResult {
  final double totalCost;
  final String breakdown;

  const StockBatchConsumeResult({required this.totalCost, required this.breakdown});

  double unitCostFor(double qtyBase) => qtyBase > 0 ? totalCost / qtyBase : 0;
}

class StockBatchDao {
  const StockBatchDao();

  Future<void> ensureTable(DatabaseExecutor db) async {
    await db.execute(StockBatchSchema.createTable);
    await db.execute(StockBatchSchema.createProductIdx);
  }

  Future<void> insertBatch(
    DatabaseExecutor db, {
    required String storeId,
    required String productId,
    String? purchaseId,
    String? invoiceNumber,
    required double qtyBase,
    required double unitCostBase,
    required DateTime createdAt,
  }) async {
    if (qtyBase <= 0) return;
    await ensureTable(db);
    await db.insert(StockBatchSchema.tableName, {
      'id': IdGenerator.generateId(prefix: 'BAT'),
      'store_id': storeId,
      'product_id': productId,
      'purchase_id': purchaseId,
      'invoice_number': invoiceNumber,
      'qty_remaining': qtyBase,
      'unit_cost': unitCostBase.roundToDouble(),
      'created_at': createdAt.toIso8601String(),
    });
  }

  Future<StockBatchConsumeResult> consumeFifo(
    DatabaseExecutor db, {
    required String productId,
    required double qtyBaseNeeded,
    required double fallbackUnitCost,
  }) async {
    await ensureTable(db);
    final rows = await db.query(
      StockBatchSchema.tableName,
      where: 'product_id = ? AND qty_remaining > 0',
      whereArgs: [productId],
      orderBy: 'created_at ASC',
    );

    double remaining = qtyBaseNeeded;
    double totalCost = 0;
    final parts = <String>[];

    for (final r in rows) {
      if (remaining <= 0) break;
      final batchQty = (r['qty_remaining'] as num).toDouble();
      final batchCost = (r['unit_cost'] as num).toDouble();
      final take = remaining <= batchQty ? remaining : batchQty;

      totalCost += take * batchCost;
      remaining -= take;
      parts.add('${take.toStringAsFixed(0)}x @ ${CurrencyFormatter.format(batchCost)}');

      await db.update(
        StockBatchSchema.tableName,
        {'qty_remaining': batchQty - take},
        where: 'id = ?',
        whereArgs: [r['id']],
      );
    }

    if (remaining > 0) {
      totalCost += remaining * fallbackUnitCost;
      parts.add('${remaining.toStringAsFixed(0)}x @ ${CurrencyFormatter.format(fallbackUnitCost)}');
    }

    return StockBatchConsumeResult(totalCost: totalCost, breakdown: parts.join(' + '));
  }

  Future<int> backfillFromPurchases(DatabaseExecutor db, {String? storeId}) async {
    await ensureTable(db);
    if (storeId != null && storeId.isNotEmpty) {
      await db.delete(StockBatchSchema.tableName, where: 'store_id = ?', whereArgs: [storeId]);
    } else {
      await db.delete(StockBatchSchema.tableName);
    }

    final whereStore = (storeId != null && storeId.isNotEmpty) ? 'AND p.store_id = ?' : '';
    final args = (storeId != null && storeId.isNotEmpty) ? [storeId] : <Object?>[];

    final rows = await db.rawQuery('''
      SELECT p.id AS purchase_id, p.store_id, p.invoice_number, p.created_at,
             p.total_amount, p.service_fee, p.shipping_fee, p.shipping_discount, p.voucher_discount,
             pi.product_id, pi.quantity, pi.conversion_factor, pi.unit_cost
      FROM purchase_items pi
      INNER JOIN purchases p ON p.id = pi.purchase_id
      WHERE p.status = 'received' AND p.purchase_type != 'co_order' $whereStore
      ORDER BY p.created_at ASC
    ''', args);

    int inserted = 0;
    for (final r in rows) {
      final qty = (r['quantity'] as num?)?.toDouble() ?? 0;
      final factor = (r['conversion_factor'] as num?)?.toDouble() ?? 1;
      final qtyBase = qty * (factor > 0 ? factor : 1);
      if (qtyBase <= 0) continue;

      final totalAmount = (r['total_amount'] as num?)?.toDouble() ?? 0;
      final grandTotal = (totalAmount +
              ((r['service_fee'] as num?)?.toDouble() ?? 0) +
              ((r['shipping_fee'] as num?)?.toDouble() ?? 0) -
              ((r['shipping_discount'] as num?)?.toDouble() ?? 0) -
              ((r['voucher_discount'] as num?)?.toDouble() ?? 0))
          .clamp(0.0, double.infinity);
      final netFactor = totalAmount > 0 ? (grandTotal / totalAmount) : 1.0;
      final baseCost = (((r['unit_cost'] as num?)?.toDouble() ?? 0) / (factor > 0 ? factor : 1)) * netFactor;

      await insertBatch(
        db,
        storeId: r['store_id']?.toString() ?? '',
        productId: r['product_id']?.toString() ?? '',
        purchaseId: r['purchase_id']?.toString(),
        invoiceNumber: r['invoice_number']?.toString(),
        qtyBase: qtyBase,
        unitCostBase: baseCost,
        createdAt: DateTime.tryParse(r['created_at']?.toString() ?? '') ?? DateTime.now(),
      );
      inserted++;
    }

    // Potong batch terlama sesuai riwayat penjualan aktif agar sisa batch sinkron
    final soldStoreWhere = (storeId != null && storeId.isNotEmpty) ? 'AND s.store_id = ?' : '';
    final soldRows = await db.rawQuery('''
      SELECT si.product_id, SUM(si.quantity * COALESCE(si.conversion_factor, 1.0)) AS sold_qty
      FROM sale_items si
      INNER JOIN sales s ON s.id = si.sale_id
      WHERE UPPER(s.status) != 'VOIDED' $soldStoreWhere
      GROUP BY si.product_id
    ''', args);

    for (final sr in soldRows) {
      final pid = sr['product_id']?.toString() ?? '';
      final soldQty = (sr['sold_qty'] as num?)?.toDouble() ?? 0;
      if (pid.isEmpty || soldQty <= 0) continue;
      await consumeFifo(db, productId: pid, qtyBaseNeeded: soldQty, fallbackUnitCost: 0);
    }

    return inserted;
  }
}
