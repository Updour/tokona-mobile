import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/utils/id_generator.dart';
import 'package:tokona/features/product/data/daos/stock_mutation_dao.dart';
import 'package:tokona/features/product/domain/models/stock_mutation_model.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';

class PurchaseReturnStockHelper {
  const PurchaseReturnStockHelper._();

  static Future<void> deductStockAndBatches(
    Transaction txn, {
    required String storeId,
    required String purchaseId,
    required String invoiceNumber,
    required List<PurchaseReturnItem> items,
    required String reason,
    required DateTime now,
  }) async {
    for (final item in items) {
      if (item.qtyBase <= 0) continue;
      double toDeduct = item.qtyBase;
      final batches = await txn.query(
        'stock_batches',
        where: 'purchase_id = ? AND product_id = ? AND qty_remaining > 0',
        whereArgs: [purchaseId, item.productId],
        orderBy: 'created_at DESC',
      );
      for (final b in batches) {
        if (toDeduct <= 0) break;
        final rem = (b['qty_remaining'] as num?)?.toDouble() ?? 0.0;
        final take = rem >= toDeduct ? toDeduct : rem;
        await txn.update('stock_batches', {'qty_remaining': (rem - take).clamp(0.0, double.infinity)}, where: 'id = ?', whereArgs: [b['id']]);
        toDeduct -= take;
      }
      await _adjustProductStock(
        txn,
        storeId: storeId,
        purchaseId: purchaseId,
        item: item,
        deltaQty: -item.qtyBase,
        mutationType: 'out',
        mutationReason: 'purchase_return',
        notes: 'Retur Belanja $invoiceNumber: $reason',
        now: now,
      );
    }
  }

  static Future<void> restoreStockAndBatches(
    Transaction txn, {
    required PurchaseReturnModel ret,
    required String rejectReason,
    required DateTime now,
  }) async {
    for (final item in ret.items) {
      if (item.qtyBase <= 0) continue;
      final batches = await txn.query(
        'stock_batches',
        where: 'purchase_id = ? AND product_id = ?',
        whereArgs: [ret.purchaseId, item.productId],
        orderBy: 'created_at DESC',
        limit: 1,
      );
      if (batches.isNotEmpty) {
        final rem = (batches.first['qty_remaining'] as num?)?.toDouble() ?? 0.0;
        await txn.update('stock_batches', {'qty_remaining': rem + item.qtyBase}, where: 'id = ?', whereArgs: [batches.first['id']]);
      }
      await _adjustProductStock(
        txn,
        storeId: ret.storeId,
        purchaseId: ret.purchaseId,
        item: item,
        deltaQty: item.qtyBase,
        mutationType: 'in',
        mutationReason: 'purchase_return_rejected',
        notes: 'Retur Ditolak ${ret.invoiceNumber}: $rejectReason (stok kembali)',
        now: now,
      );
    }
  }

  static Future<void> adjustBatchCostForPartialRefund(
    Transaction txn, {
    required String purchaseId,
    required List<PurchaseReturnItem> items,
    required double totalRefund,
  }) async {
    final perItemFallback = items.isNotEmpty ? (totalRefund / items.length) : totalRefund;
    for (final item in items) {
      final itemRefund = item.refundAmount > 0 ? item.refundAmount : perItemFallback;
      final batches = await txn.query('stock_batches', where: 'purchase_id = ? AND product_id = ? AND qty_remaining > 0', whereArgs: [purchaseId, item.productId]);
      final totalBatchRem = batches.fold<double>(0.0, (a, b) => a + ((b['qty_remaining'] as num?)?.toDouble() ?? 0.0));
      for (final b in batches) {
        final rem = (b['qty_remaining'] as num?)?.toDouble() ?? 0.0;
        final cost = (b['unit_cost'] as num?)?.toDouble() ?? 0.0;
        if (rem <= 0 || totalBatchRem <= 0) continue;
        final share = itemRefund * (rem / totalBatchRem);
        final reducedCost = (cost - (share / rem)).clamp(0.0, cost);
        await txn.update('stock_batches', {'unit_cost': reducedCost.roundToDouble()}, where: 'id = ?', whereArgs: [b['id']]);
      }
      final allActive = await txn.query('stock_batches', where: 'product_id = ? AND qty_remaining > 0', whereArgs: [item.productId]);
      double sumQty = 0.0, sumVal = 0.0;
      for (final ab in allActive) {
        final q = (ab['qty_remaining'] as num?)?.toDouble() ?? 0.0;
        final c = (ab['unit_cost'] as num?)?.toDouble() ?? 0.0;
        sumQty += q;
        sumVal += q * c;
      }
      if (sumQty > 0) {
        await txn.update(
          DatabaseTables.products,
          {DatabaseTables.columnProductBaseCostPrice: (sumVal / sumQty).roundToDouble(), DatabaseTables.columnUpdatedAt: DateTime.now().toIso8601String()},
          where: '${DatabaseTables.columnId} = ?',
          whereArgs: [item.productId],
        );
      }
    }
  }

  static Future<void> _adjustProductStock(
    Transaction txn, {
    required String storeId,
    required String purchaseId,
    required PurchaseReturnItem item,
    required double deltaQty,
    required String mutationType,
    required String mutationReason,
    required String notes,
    required DateTime now,
  }) async {
    final prodRows = await txn.query(DatabaseTables.products, where: '${DatabaseTables.columnId} = ?', whereArgs: [item.productId], limit: 1);
    if (prodRows.isEmpty) return;
    final prevStock = (prodRows.first[DatabaseTables.columnProductStockBase] as num?)?.toDouble() ?? 0.0;
    final nextStock = (prevStock + deltaQty).clamp(0.0, double.infinity);
    await txn.update(
      DatabaseTables.products,
      {DatabaseTables.columnProductStockBase: nextStock, DatabaseTables.columnUpdatedAt: now.toIso8601String()},
      where: '${DatabaseTables.columnId} = ?',
      whereArgs: [item.productId],
    );
    await const StockMutationDao().insert(
      txn,
      StockMutationModel(
        id: IdGenerator.generateId(prefix: 'MUT'),
        storeId: storeId,
        productId: item.productId,
        productName: item.productName,
        type: mutationType,
        quantity: deltaQty.abs(),
        previousStock: prevStock,
        currentStock: nextStock,
        reason: mutationReason,
        referenceId: purchaseId,
        notes: notes,
        createdAt: now,
      ),
    );
  }
}
