import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/report/domain/models/daily_trend_point.dart';
import 'package:tokona/features/report/domain/models/report_summary_model.dart';
import 'package:tokona/features/report/domain/models/top_product_model.dart';

class ReportDao {
  const ReportDao();

  Future<ReportSummaryModel> getSummary(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startIso = startDate.toIso8601String();
    final endIso = endDate.toIso8601String();

    final salesResult = await db.rawQuery(
      '''
      SELECT 
        COUNT(${DatabaseTables.columnId}) as tx_count,
        COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) as total_revenue
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, startIso, endIso],
    );

    final txCount = (salesResult.first['tx_count'] as num?)?.toInt() ?? 0;
    final totalRevenue = (salesResult.first['total_revenue'] as num?)?.toDouble() ?? 0.0;

    final cogsResult = await db.rawQuery(
      '''
      SELECT 
        COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice}), 0.0) as total_cogs
      FROM ${DatabaseTables.saleItems} si
      INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
      WHERE s.${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND s.${DatabaseTables.columnCreatedAt} >= ?
        AND s.${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, startIso, endIso],
    );

    final totalCogs = (cogsResult.first['total_cogs'] as num?)?.toDouble() ?? 0.0;

    final purchaseResult = await db.rawQuery(
      '''
      SELECT 
        COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount})), 0.0) as total_purchase
      FROM ${DatabaseTables.purchases}
      WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
        AND LOWER(${DatabaseTables.columnPurchaseStatus}) = 'received'
        AND LOWER(${DatabaseTables.columnPurchaseType}) != 'co_order'
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, startIso, endIso],
    );

    double totalPurchaseSpend = (purchaseResult.first['total_purchase'] as num?)?.toDouble() ?? 0.0;
    try {
      final retSpendRes = await db.rawQuery(
        "SELECT COALESCE(SUM(refund_amount), 0.0) as refunded_amt FROM ${DatabaseTables.purchaseReturns} WHERE store_id = ? AND status = 'refunded' AND COALESCE(refunded_at, created_at) >= ? AND COALESCE(refunded_at, created_at) <= ?",
        [storeId, startIso, endIso],
      );
      totalPurchaseSpend = (totalPurchaseSpend - ((retSpendRes.first['refunded_amt'] as num?)?.toDouble() ?? 0.0)).clamp(0.0, double.infinity);
    } catch (_) {}

    final refundResult = await db.rawQuery(
      '''
      SELECT 
        COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnPurchaseTotalAmount} + ${DatabaseTables.columnPurchaseServiceFee} + ${DatabaseTables.columnPurchaseShippingFee} - ${DatabaseTables.columnPurchaseShippingDiscount} - ${DatabaseTables.columnPurchaseVoucherDiscount})), 0.0) as pending_refund
      FROM ${DatabaseTables.purchases}
      WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
        AND ${DatabaseTables.columnPurchaseRefundStatus} IN ('pending_refund', 'pending')
      ''',
      [storeId],
    );

    double totalPendingRefund = (refundResult.first['pending_refund'] as num?)?.toDouble() ?? 0.0;
    try {
      final retPendingRes = await db.rawQuery(
        "SELECT COALESCE(SUM(refund_amount), 0.0) as ret_pending FROM ${DatabaseTables.purchaseReturns} WHERE store_id = ? AND status IN ('requested', 'approved', 'shipped_back')",
        [storeId],
      );
      totalPendingRefund += (retPendingRes.first['ret_pending'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {}

    final coProfitResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(${DatabaseTables.columnPurchaseCoProfit}), 0.0) as total_co_profit
      FROM ${DatabaseTables.purchases}
      WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
        AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled'
        AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order'
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, startIso, endIso],
    );
    final totalCoProfit = (coProfitResult.first['total_co_profit'] as num?)?.toDouble() ?? 0.0;

    final grossProfit = totalRevenue - totalCogs + totalCoProfit;
    final profitMargin = totalRevenue > 0 ? (grossProfit / totalRevenue) * 100 : 0.0;
    final averageBasket = txCount > 0 ? totalRevenue / txCount : 0.0;

    final stockValRes = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(MAX(0.0, ${DatabaseTables.columnProductStockBase}) * ${DatabaseTables.columnProductBaseCostPrice}), 0.0) as stock_val
      FROM ${DatabaseTables.products}
      WHERE ${DatabaseTables.columnProductStoreId} = ?
      ''',
      [storeId],
    );
    final double totalStockValuation = (stockValRes.first['stock_val'] as num?)?.toDouble() ?? 0.0;

    final span = endDate.difference(startDate);
    final prevStartIso = startDate.subtract(span.inMilliseconds > 0 ? span : const Duration(days: 1)).toIso8601String();
    final prevEndIso = startDate.subtract(const Duration(milliseconds: 1)).toIso8601String();
    final prevSalesRes = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) as prev_rev
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, prevStartIso, prevEndIso],
    );
    final prevRev = (prevSalesRes.first['prev_rev'] as num?)?.toDouble() ?? 0.0;
    final prevCogsRes = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice}), 0.0) as prev_cogs
      FROM ${DatabaseTables.saleItems} si
      INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
      WHERE s.${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND s.${DatabaseTables.columnCreatedAt} >= ?
        AND s.${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, prevStartIso, prevEndIso],
    );
    final prevCogs = (prevCogsRes.first['prev_cogs'] as num?)?.toDouble() ?? 0.0;
    final prevCoRes = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(${DatabaseTables.columnPurchaseCoProfit}), 0.0) as prev_co_profit
      FROM ${DatabaseTables.purchases}
      WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
        AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled'
        AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order'
        AND ${DatabaseTables.columnCreatedAt} >= ?
        AND ${DatabaseTables.columnCreatedAt} <= ?
      ''',
      [storeId, prevStartIso, prevEndIso],
    );
    final prevCoProfit = (prevCoRes.first['prev_co_profit'] as num?)?.toDouble() ?? 0.0;
    final prevProfit = prevRev - prevCogs + prevCoProfit;

    final revenueGrowthPct = prevRev > 0 ? ((totalRevenue - prevRev) / prevRev) * 100 : null;
    final profitGrowthPct = prevProfit > 0 ? ((grossProfit - prevProfit) / prevProfit) * 100 : null;

    return ReportSummaryModel(
      totalRevenue: totalRevenue,
      totalCogs: totalCogs,
      grossProfit: grossProfit,
      profitMargin: profitMargin,
      transactionCount: txCount,
      averageBasket: averageBasket,
      totalPurchaseSpend: totalPurchaseSpend,
      totalPendingRefund: totalPendingRefund,
      totalStockValuation: totalStockValuation,
      revenueGrowthPct: revenueGrowthPct,
      profitGrowthPct: profitGrowthPct,
    );
  }

  Future<List<TopProductModel>> getTopProducts(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
    int limit = 5,
  }) async {
    final startIso = startDate.toIso8601String();
    final endIso = endDate.toIso8601String();

    final result = await db.rawQuery(
      '''
      SELECT 
        si.${DatabaseTables.columnSaleItemProductId} as product_id,
        p.${DatabaseTables.columnProductName} as product_name,
        p.${DatabaseTables.columnProductCategory} as product_category,
        COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0)), 0.0) as qty_sold,
        COALESCE(SUM(si.${DatabaseTables.columnSaleItemSubtotal}), 0.0) as total_revenue,
        COALESCE(SUM((si.${DatabaseTables.columnSaleItemSubtotal} * CASE WHEN s.${DatabaseTables.columnSaleTotalAmount} > 0 THEN s.${DatabaseTables.columnSaleFinalAmount} / s.${DatabaseTables.columnSaleTotalAmount} ELSE 1.0 END) - (si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice})), 0.0) as total_profit
      FROM ${DatabaseTables.saleItems} si
      INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
      INNER JOIN ${DatabaseTables.products} p ON si.${DatabaseTables.columnSaleItemProductId} = p.${DatabaseTables.columnId}
      WHERE s.${DatabaseTables.columnSaleStoreId} = ?
        AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
        AND s.${DatabaseTables.columnCreatedAt} >= ?
        AND s.${DatabaseTables.columnCreatedAt} <= ?
      GROUP BY si.${DatabaseTables.columnSaleItemProductId}, p.${DatabaseTables.columnProductName}, p.${DatabaseTables.columnProductCategory}
      ORDER BY qty_sold DESC
      LIMIT ?
      ''',
      [storeId, startIso, endIso, limit],
    );

    return result.map((row) {
      return TopProductModel(
        productId: row['product_id'] as String,
        productName: row['product_name'] as String,
        category: row['product_category'] as String?,
        quantitySold: (row['qty_sold'] as num).toDouble(),
        revenue: (row['total_revenue'] as num).toDouble(),
        profit: (row['total_profit'] as num).toDouble(),
      );
    }).toList();
  }

  Future<List<DailyTrendPoint>> getDailyTrend(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startIso = startDate.toIso8601String();
    final endIso = endDate.toIso8601String();

    final result = await db.rawQuery(
      '''
      SELECT 
        s.sale_date,
        s.daily_revenue,
        COALESCE(c.daily_cogs, 0.0) as daily_cogs,
        COALESCE(co.daily_co_profit, 0.0) as daily_co_profit
      FROM (
        SELECT 
          substr(${DatabaseTables.columnCreatedAt}, 1, 10) as sale_date,
          COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) as daily_revenue
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY sale_date
      ) s
      LEFT JOIN (
        SELECT 
          substr(s2.${DatabaseTables.columnCreatedAt}, 1, 10) as sale_date,
          COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice}), 0.0) as daily_cogs
        FROM ${DatabaseTables.saleItems} si
        INNER JOIN ${DatabaseTables.sales} s2 ON si.${DatabaseTables.columnSaleItemSaleId} = s2.${DatabaseTables.columnId}
        WHERE s2.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s2.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND s2.${DatabaseTables.columnCreatedAt} >= ?
          AND s2.${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY sale_date
      ) c ON s.sale_date = c.sale_date
      LEFT JOIN (
        SELECT
          substr(${DatabaseTables.columnCreatedAt}, 1, 10) as sale_date,
          COALESCE(SUM(${DatabaseTables.columnPurchaseCoProfit}), 0.0) as daily_co_profit
        FROM ${DatabaseTables.purchases}
        WHERE ${DatabaseTables.columnPurchaseStoreId} = ?
          AND LOWER(${DatabaseTables.columnPurchaseStatus}) != 'cancelled'
          AND LOWER(${DatabaseTables.columnPurchaseType}) = 'co_order'
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY sale_date
      ) co ON s.sale_date = co.sale_date
      ORDER BY s.sale_date ASC
      ''',
      [storeId, startIso, endIso, storeId, startIso, endIso, storeId, startIso, endIso],
    );

    return result.map((row) {
      final revenue = (row['daily_revenue'] as num).toDouble();
      final cogs = (row['daily_cogs'] as num).toDouble();
      final coProfit = (row['daily_co_profit'] as num?)?.toDouble() ?? 0.0;
      return DailyTrendPoint(
        dateString: row['sale_date'] as String,
        revenue: revenue,
        profit: revenue - cogs + coProfit,
      );
    }).toList();
  }
}
