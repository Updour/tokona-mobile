import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/utils/id_generator.dart';
import 'package:tokona/features/pos/domain/models/cart_item_model.dart';
import 'package:tokona/features/product/data/daos/stock_batch_dao.dart';
import 'package:tokona/features/product/data/daos/stock_mutation_dao.dart';
import 'package:tokona/features/product/data/schemas/stock_batch_schema.dart';
import 'package:tokona/features/product/domain/models/stock_mutation_model.dart';
import 'package:tokona/features/purchase/data/daos/payment_account_dao.dart';

class SaleAdjustmentService {
  SaleAdjustmentService._();

  static Future<void> markPendingTransferPaid({
    required String saleId,
    required String storeId,
  }) async {
    final db = await AppDatabase.instance.database;
    final nowIso = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final rows = await txn.query(
        DatabaseTables.sales,
        where: '${DatabaseTables.columnId} = ?',
        whereArgs: [saleId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final row = rows.first;
      final status = (row[DatabaseTables.columnSaleStatus]?.toString() ?? '').toUpperCase();
      if (status != 'PENDING_TRANSFER') return;

      final method = row[DatabaseTables.columnSalePaymentMethod]?.toString() ?? 'Transfer Bank';
      final amount = (row[DatabaseTables.columnSaleFinalAmount] as num?)?.toDouble() ?? 0.0;

      await txn.update(
        DatabaseTables.sales,
        {
          DatabaseTables.columnSaleStatus: 'COMPLETED',
          DatabaseTables.columnSaleCashPaid: amount,
          DatabaseTables.columnUpdatedAt: nowIso,
        },
        where: '${DatabaseTables.columnId} = ?',
        whereArgs: [saleId],
      );

      await const PaymentAccountDao().adjustBalance(
        txn,
        storeId: storeId,
        accountNameOrId: method,
        deltaAmount: amount,
      );
    });
  }

  static Future<void> returnSaleItem({
    required String saleId,
    required String saleItemId,
    required String storeId,
    required double returnQty,
  }) async {
    if (returnQty <= 0) return;
    final db = await AppDatabase.instance.database;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final saleRows = await txn.query(DatabaseTables.sales, where: '${DatabaseTables.columnId} = ?', whereArgs: [saleId], limit: 1);
      final itemRows = await txn.query(DatabaseTables.saleItems, where: '${DatabaseTables.columnId} = ?', whereArgs: [saleItemId], limit: 1);
      if (saleRows.isEmpty || itemRows.isEmpty) return;

      final sale = saleRows.first;
      final item = itemRows.first;
      final origQty = (item[DatabaseTables.columnSaleItemQuantity] as num).toDouble();
      final actualReturn = returnQty > origQty ? origQty : returnQty;
      final factor = (item[DatabaseTables.columnSaleItemConversionFactor] as num?)?.toDouble() ?? 1.0;
      final sellPrice = (item[DatabaseTables.columnSaleItemSellingPrice] as num).toDouble();
      final costPrice = (item[DatabaseTables.columnSaleItemCostPrice] as num?)?.toDouble() ?? 0.0;
      final productId = item[DatabaseTables.columnSaleItemProductId] as String;
      final invoice = sale[DatabaseTables.columnSaleInvoiceNumber]?.toString() ?? saleId;
      final method = sale[DatabaseTables.columnSalePaymentMethod]?.toString() ?? 'Kas Tunai';
      final status = (sale[DatabaseTables.columnSaleStatus]?.toString() ?? '').toUpperCase();
      final returnValue = actualReturn * sellPrice;
      final returnBaseQty = actualReturn * factor;

      final prodRows = await txn.query(DatabaseTables.products, where: '${DatabaseTables.columnId} = ?', whereArgs: [productId], limit: 1);
      if (prodRows.isNotEmpty) {
        final prevStock = (prodRows.first[DatabaseTables.columnProductStockBase] as num?)?.toDouble() ?? 0.0;
        final newStock = prevStock + returnBaseQty;
        await txn.update(
          DatabaseTables.products,
          {DatabaseTables.columnProductStockBase: newStock, DatabaseTables.columnUpdatedAt: now.toIso8601String()},
          where: '${DatabaseTables.columnId} = ?',
          whereArgs: [productId],
        );
        await const StockBatchDao().insertBatch(
          txn,
          storeId: storeId,
          productId: productId,
          invoiceNumber: 'RETUR-$invoice',
          qtyBase: returnBaseQty,
          unitCostBase: costPrice > 0 ? costPrice : ((prodRows.first[DatabaseTables.columnProductBaseCostPrice] as num?)?.toDouble() ?? 0.0),
          createdAt: now,
        );
        await const StockMutationDao().insert(
          txn,
          StockMutationModel(
            id: IdGenerator.generateId(prefix: 'MUT'),
            storeId: storeId,
            productId: productId,
            productName: prodRows.first[DatabaseTables.columnProductName]?.toString(),
            type: 'in',
            quantity: returnBaseQty,
            previousStock: prevStock,
            currentStock: newStock,
            reason: 'retur',
            referenceId: invoice,
            notes: 'Retur $actualReturn ${item[DatabaseTables.columnSaleItemUnitName]} ($invoice)',
            createdAt: now,
          ),
        );
      }

      if (actualReturn >= origQty) {
        await txn.delete(DatabaseTables.saleItems, where: '${DatabaseTables.columnId} = ?', whereArgs: [saleItemId]);
      } else {
        final remQty = origQty - actualReturn;
        await txn.update(
          DatabaseTables.saleItems,
          {
            DatabaseTables.columnSaleItemQuantity: remQty,
            DatabaseTables.columnSaleItemSubtotal: remQty * sellPrice,
          },
          where: '${DatabaseTables.columnId} = ?',
          whereArgs: [saleItemId],
        );
      }

      final remItems = await txn.rawQuery(
        'SELECT COALESCE(SUM(${DatabaseTables.columnSaleItemSubtotal}), 0.0) AS tot, COUNT(*) AS cnt FROM ${DatabaseTables.saleItems} WHERE ${DatabaseTables.columnSaleItemSaleId} = ?',
        [saleId],
      );
      final newTotal = (remItems.first['tot'] as num?)?.toDouble() ?? 0.0;
      final remCount = (remItems.first['cnt'] as num?)?.toInt() ?? 0;
      final discount = (sale[DatabaseTables.columnSaleDiscountAmount] as num?)?.toDouble() ?? 0.0;
      final newFinal = (newTotal - discount).clamp(0.0, double.infinity);

      await txn.update(
        DatabaseTables.sales,
        {
          DatabaseTables.columnSaleTotalAmount: newTotal,
          DatabaseTables.columnSaleFinalAmount: newFinal,
          if (remCount == 0) DatabaseTables.columnSaleStatus: 'VOIDED',
          DatabaseTables.columnUpdatedAt: now.toIso8601String(),
        },
        where: '${DatabaseTables.columnId} = ?',
        whereArgs: [saleId],
      );

      if (status != 'PENDING_TRANSFER') {
        if (method.toUpperCase() == 'KASBON') {
          final custId = sale[DatabaseTables.columnSaleCustomerId] as String?;
          if (custId != null && custId.isNotEmpty) {
            await txn.rawUpdate(
              'UPDATE ${DatabaseTables.customers} SET ${DatabaseTables.columnCustomerReceivableBalance} = MAX(0.0, ${DatabaseTables.columnCustomerReceivableBalance} - ?), ${DatabaseTables.columnUpdatedAt} = ? WHERE ${DatabaseTables.columnId} = ?',
              [returnValue, now.toIso8601String(), custId],
            );
          }
        } else {
          await const PaymentAccountDao().adjustBalance(
            txn,
            storeId: storeId,
            accountNameOrId: method,
            deltaAmount: -returnValue,
          );
        }
      }
    });
  }

  static Future<double> previewFifoCartCost(List<CartItemModel> items) async {
    if (items.isEmpty) return 0.0;
    final db = await AppDatabase.instance.database;
    await const StockBatchDao().ensureTable(db);
    double total = 0.0;
    for (final item in items) {
      double needed = item.quantity * item.conversionFactor;
      final batches = await db.query(
        StockBatchSchema.tableName,
        where: 'product_id = ? AND qty_remaining > 0',
        whereArgs: [item.product.id],
        orderBy: 'created_at ASC',
      );
      for (final b in batches) {
        if (needed <= 0) break;
        final q = (b['qty_remaining'] as num).toDouble();
        final c = (b['unit_cost'] as num).toDouble();
        final take = needed <= q ? needed : q;
        total += take * c;
        needed -= take;
      }
      if (needed > 0) total += needed * item.baseCostPrice;
    }
    return total;
  }
}
