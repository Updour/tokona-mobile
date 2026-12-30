import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/utils/id_generator.dart';
import 'package:tokona/features/purchase/data/daos/payment_account_dao.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_stock_helper.dart';
import 'package:tokona/features/purchase/data/schemas/purchase_return_schema.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';

class PurchaseReturnDao {
  const PurchaseReturnDao();

  Future<void> ensureTable(DatabaseExecutor db) => PurchaseReturnSchema.create(db);

  Future<Map<String, double>> getReturnableQtyMap(PurchaseModel purchase) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final existingReturns = await getByPurchaseId(purchase.id);
    final alreadyReturnedByProduct = <String, double>{};
    for (final ret in existingReturns) {
      if (ret.status == PurchaseReturnStatus.rejected) continue;
      for (final item in ret.items) {
        alreadyReturnedByProduct[item.productId] = (alreadyReturnedByProduct[item.productId] ?? 0.0) + item.qtyBase;
      }
    }

    final result = <String, double>{};
    for (final item in purchase.items) {
      double batchQty = item.totalBaseQuantity;
      if (purchase.addToStock) {
        final rows = await db.rawQuery(
          'SELECT COALESCE(SUM(qty_remaining), 0) AS rem FROM stock_batches WHERE purchase_id = ? AND product_id = ?',
          [purchase.id, item.productId],
        );
        final rem = (rows.first['rem'] as num?)?.toDouble();
        if (rem != null && rem >= 0) {
          final hasBatch = await db.rawQuery(
            'SELECT COUNT(*) AS cnt FROM stock_batches WHERE purchase_id = ? AND product_id = ?',
            [purchase.id, item.productId],
          );
          if (((hasBatch.first['cnt'] as int?) ?? 0) > 0) batchQty = rem;
        }
      }
      final already = alreadyReturnedByProduct[item.productId] ?? 0.0;
      result[item.productId] = (batchQty - already).clamp(0.0, item.totalBaseQuantity);
    }
    return result;
  }

  Future<PurchaseReturnModel> createReturn({
    required PurchaseModel purchase,
    required PurchaseReturnType returnType,
    required String reason,
    required List<PurchaseReturnItem> items,
    required double refundAmount,
    required bool deductStock,
    String? notes,
    String? proofImagePath,
    String? returnTrackingNumber,
    int returnShipDays = 5,
  }) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final now = DateTime.now();
    final id = IdGenerator.generateId(prefix: 'RET');
    final hasTrack = returnTrackingNumber != null && returnTrackingNumber.trim().isNotEmpty;
    final status = (returnType == PurchaseReturnType.returnGoodsRefund && hasTrack)
        ? PurchaseReturnStatus.shippedBack
        : PurchaseReturnStatus.requested;
    final deadline = returnType == PurchaseReturnType.returnGoodsRefund ? now.add(Duration(days: returnShipDays)) : null;

    await db.transaction((txn) async {
      await txn.insert(DatabaseTables.purchaseReturns, {
        'id': id,
        'store_id': purchase.storeId,
        'purchase_id': purchase.id,
        'invoice_number': purchase.invoiceNumber,
        'supplier_name': purchase.supplierName,
        'platform': purchase.platform,
        'device_tag': purchase.deviceTag,
        'payment_account': purchase.paymentAccount,
        'return_type': returnType.code,
        'status': status.code,
        'reason': reason,
        'notes': notes,
        'proof_image_path': proofImagePath,
        'return_tracking_number': hasTrack ? returnTrackingNumber.trim() : null,
        'refund_amount': refundAmount,
        'deduct_stock': deductStock ? 1 : 0,
        'items_json': jsonEncode(items.map((e) => e.toJson()).toList()),
        'return_deadline': deadline?.toIso8601String(),
        'auto_refunded': 0,
        'received_at': purchase.updatedAt.toIso8601String(),
        'refunded_at': null,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });

      if (purchase.addToStock && items.isNotEmpty) {
        if (deductStock) {
          await PurchaseReturnStockHelper.deductStockAndBatches(
            txn,
            storeId: purchase.storeId,
            purchaseId: purchase.id,
            invoiceNumber: purchase.invoiceNumber,
            items: items,
            reason: reason,
            now: now,
          );
        } else if (refundAmount > 0) {
          await PurchaseReturnStockHelper.adjustBatchCostForPartialRefund(txn, purchaseId: purchase.id, items: items, totalRefund: refundAmount);
        }
      }
    });

    final rows = await db.query(DatabaseTables.purchaseReturns, where: 'id = ?', whereArgs: [id], limit: 1);
    return PurchaseReturnModel.fromMap(rows.first);
  }

  Future<void> approveReturn(String returnId) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    await db.update(
      DatabaseTables.purchaseReturns,
      {'status': PurchaseReturnStatus.approved.code, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [returnId],
    );
  }

  Future<PurchaseReturnModel?> rejectReturn(String returnId, {String rejectReason = 'Ditolak penjual / marketplace'}) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final now = DateTime.now();
    PurchaseReturnModel? updated;
    await db.transaction((txn) async {
      final rows = await txn.query(DatabaseTables.purchaseReturns, where: 'id = ?', whereArgs: [returnId], limit: 1);
      if (rows.isEmpty) return;
      final ret = PurchaseReturnModel.fromMap(rows.first);
      if (ret.isRejected || ret.isCompleted) {
        updated = ret;
        return;
      }
      final combinedNotes = (ret.notes != null && ret.notes!.isNotEmpty) ? '${ret.notes}\nDitolak: $rejectReason' : 'Ditolak: $rejectReason';
      await txn.update(
        DatabaseTables.purchaseReturns,
        {'status': PurchaseReturnStatus.rejected.code, 'notes': combinedNotes, 'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [returnId],
      );
      if (ret.deductStock && ret.items.isNotEmpty) {
        await PurchaseReturnStockHelper.restoreStockAndBatches(txn, ret: ret, rejectReason: rejectReason, now: now);
      }
      final after = await txn.query(DatabaseTables.purchaseReturns, where: 'id = ?', whereArgs: [returnId], limit: 1);
      if (after.isNotEmpty) updated = PurchaseReturnModel.fromMap(after.first);
    });
    return updated;
  }

  Future<void> updateReturnTracking(String returnId, String trackingNumber) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    await db.update(
      DatabaseTables.purchaseReturns,
      {
        'return_tracking_number': trackingNumber.trim(),
        'status': PurchaseReturnStatus.shippedBack.code,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [returnId],
    );
  }

  Future<void> updateProofImage(String returnId, String imagePath) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    await db.update(
      DatabaseTables.purchaseReturns,
      {'proof_image_path': imagePath, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [returnId],
    );
  }

  Future<PurchaseReturnModel?> markRefunded(String returnId, {bool autoRefunded = false, String? bankName}) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final now = DateTime.now();
    PurchaseReturnModel? updated;
    await db.transaction((txn) async {
      final rows = await txn.query(DatabaseTables.purchaseReturns, where: 'id = ?', whereArgs: [returnId], limit: 1);
      if (rows.isEmpty) return;
      final ret = PurchaseReturnModel.fromMap(rows.first);
      if (ret.isCompleted) {
        updated = ret;
        return;
      }
      await txn.update(
        DatabaseTables.purchaseReturns,
        {
          'status': PurchaseReturnStatus.refunded.code,
          'auto_refunded': autoRefunded ? 1 : 0,
          'refunded_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [returnId],
      );
      final targetAccount = (bankName != null && bankName.trim().isNotEmpty) ? bankName.trim() : ret.paymentAccount;
      if (targetAccount != null && targetAccount.trim().isNotEmpty && ret.refundAmount > 0) {
        await const PaymentAccountDao().adjustBalance(
          txn,
          storeId: ret.storeId,
          accountNameOrId: targetAccount,
          deltaAmount: ret.refundAmount,
        );
      }
      final after = await txn.query(DatabaseTables.purchaseReturns, where: 'id = ?', whereArgs: [returnId], limit: 1);
      if (after.isNotEmpty) updated = PurchaseReturnModel.fromMap(after.first);
    });
    return updated;
  }

  Future<List<PurchaseReturnModel>> getByPurchaseId(String purchaseId) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final rows = await db.query(DatabaseTables.purchaseReturns, where: 'purchase_id = ?', whereArgs: [purchaseId], orderBy: 'created_at DESC');
    return rows.map(PurchaseReturnModel.fromMap).toList();
  }

  Future<List<PurchaseReturnModel>> getPendingReturns(String storeId) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final rows = await db.query(
      DatabaseTables.purchaseReturns,
      where: "store_id = ? AND status IN ('requested', 'approved', 'shipped_back')",
      whereArgs: [storeId],
      orderBy: 'created_at DESC',
    );
    return rows.map(PurchaseReturnModel.fromMap).toList();
  }

  Future<List<PurchaseReturnModel>> getCompletedReturns(String storeId) async {
    final db = await AppDatabase.instance.database;
    await ensureTable(db);
    final rows = await db.query(
      DatabaseTables.purchaseReturns,
      where: "store_id = ? AND status IN ('refunded', 'rejected')",
      whereArgs: [storeId],
      orderBy: 'refunded_at DESC, updated_at DESC',
    );
    return rows.map(PurchaseReturnModel.fromMap).toList();
  }

  Future<PurchaseReturnModel?> findMatchingPendingReturn(String storeId, {double? amount, String? textHint}) async {
    final pending = await getPendingReturns(storeId);
    if (pending.isEmpty) return null;
    final lower = (textHint ?? '').toLowerCase();
    for (final ret in pending) {
      if (lower.isNotEmpty && lower.contains(ret.invoiceNumber.toLowerCase())) return ret;
    }
    if (amount != null && amount > 0) {
      final matches = pending.where((r) => (r.refundAmount - amount).abs() <= 500).toList();
      if (matches.length == 1) return matches.first;
    }
    return null;
  }
}
