import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';

class ReportAuditSummary {
  final double totalDiscount;
  final double totalRounding;
  final int voidCount;
  final double voidAmount;
  final double operatingExpenses;

  const ReportAuditSummary({
    required this.totalDiscount,
    required this.totalRounding,
    required this.voidCount,
    required this.voidAmount,
    required this.operatingExpenses,
  });

  static const empty = ReportAuditSummary(
    totalDiscount: 0,
    totalRounding: 0,
    voidCount: 0,
    voidAmount: 0,
    operatingExpenses: 0,
  );
}

class CategoryBreakdownRow {
  final String categoryName;
  final double revenue;
  final double profit;
  final double qtySold;

  const CategoryBreakdownRow({
    required this.categoryName,
    required this.revenue,
    required this.profit,
    required this.qtySold,
  });
}

class CashierBreakdownRow {
  final String cashierName;
  final double revenue;
  final int txCount;

  const CashierBreakdownRow({
    required this.cashierName,
    required this.revenue,
    required this.txCount,
  });
}

class PeakHourPoint {
  final int hour;
  final double revenue;
  final int txCount;

  const PeakHourPoint({
    required this.hour,
    required this.revenue,
    required this.txCount,
  });
}

class ReportInsightsDao {
  const ReportInsightsDao();

  Future<ReportAuditSummary> getAuditSummary(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final sIso = startDate.toIso8601String();
    final eIso = endDate.toIso8601String();
    double discount = 0;
    double rounding = 0;
    int voidCount = 0;
    double voidAmount = 0;
    double expenses = 0;

    try {
      final activeRes = await db.rawQuery('''
        SELECT
          COALESCE(SUM(${DatabaseTables.columnSaleDiscountAmount}), 0.0) AS total_disc,
          COALESCE(SUM(${DatabaseTables.columnSaleRoundingAmount}), 0.0) AS total_round
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      discount = (activeRes.first['total_disc'] as num?)?.toDouble() ?? 0.0;
      rounding = (activeRes.first['total_round'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {}

    try {
      final voidRes = await db.rawQuery('''
        SELECT
          COUNT(${DatabaseTables.columnId}) AS v_count,
          COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS v_amount
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) = 'VOIDED'
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
      ''', [storeId, sIso, eIso]);
      voidCount = (voidRes.first['v_count'] as num?)?.toInt() ?? 0;
      voidAmount = (voidRes.first['v_amount'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {}

    try {
      expenses = await const StoreExpenseDao().getTotalByPeriod(
        db,
        storeId: storeId,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (_) {}

    return ReportAuditSummary(
      totalDiscount: discount,
      totalRounding: rounding,
      voidCount: voidCount,
      voidAmount: voidAmount,
      operatingExpenses: expenses,
    );
  }

  Future<List<CategoryBreakdownRow>> getCategoryBreakdown(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final rows = await db.rawQuery('''
        SELECT
          COALESCE(NULLIF(TRIM(p.${DatabaseTables.columnProductCategory}), ''), 'Lainnya') AS cat,
          COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0)), 0.0) AS qty_sold,
          COALESCE(SUM(si.${DatabaseTables.columnSaleItemSubtotal}), 0.0) AS rev,
          COALESCE(SUM((si.${DatabaseTables.columnSaleItemSubtotal} * CASE WHEN s.${DatabaseTables.columnSaleTotalAmount} > 0 THEN s.${DatabaseTables.columnSaleFinalAmount} / s.${DatabaseTables.columnSaleTotalAmount} ELSE 1.0 END) - (si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0) * si.${DatabaseTables.columnSaleItemCostPrice})), 0.0) AS prof
        FROM ${DatabaseTables.saleItems} si
        INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
        INNER JOIN ${DatabaseTables.products} p ON si.${DatabaseTables.columnSaleItemProductId} = p.${DatabaseTables.columnId}
        WHERE s.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND s.${DatabaseTables.columnCreatedAt} >= ?
          AND s.${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY cat
        ORDER BY rev DESC
      ''', [storeId, startDate.toIso8601String(), endDate.toIso8601String()]);

      return rows
          .map((r) => CategoryBreakdownRow(
                categoryName: r['cat']?.toString() ?? 'Lainnya',
                revenue: (r['rev'] as num?)?.toDouble() ?? 0.0,
                profit: (r['prof'] as num?)?.toDouble() ?? 0.0,
                qtySold: (r['qty_sold'] as num?)?.toDouble() ?? 0.0,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<CashierBreakdownRow>> getCashierBreakdown(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final rows = await db.rawQuery('''
        SELECT
          COALESCE(NULLIF(TRIM(u.${DatabaseTables.columnUserFullName}), ''), 'Kasir Utama') AS cashier,
          COUNT(s.${DatabaseTables.columnId}) AS tx_count,
          COALESCE(SUM(s.${DatabaseTables.columnSaleFinalAmount}), 0.0) AS rev
        FROM ${DatabaseTables.sales} s
        LEFT JOIN ${DatabaseTables.users} u ON s.${DatabaseTables.columnSaleUserId} = u.${DatabaseTables.columnId}
        WHERE s.${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND s.${DatabaseTables.columnCreatedAt} >= ?
          AND s.${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY cashier
        ORDER BY rev DESC
      ''', [storeId, startDate.toIso8601String(), endDate.toIso8601String()]);

      return rows
          .map((r) => CashierBreakdownRow(
                cashierName: r['cashier']?.toString() ?? 'Kasir Utama',
                revenue: (r['rev'] as num?)?.toDouble() ?? 0.0,
                txCount: (r['tx_count'] as num?)?.toInt() ?? 0,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<PeakHourPoint>> getPeakHours(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final rows = await db.rawQuery('''
        SELECT
          CAST(substr(${DatabaseTables.columnCreatedAt}, 12, 2) AS INTEGER) AS hr,
          COUNT(${DatabaseTables.columnId}) AS tx_count,
          COALESCE(SUM(${DatabaseTables.columnSaleFinalAmount}), 0.0) AS rev
        FROM ${DatabaseTables.sales}
        WHERE ${DatabaseTables.columnSaleStoreId} = ?
          AND UPPER(${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND ${DatabaseTables.columnCreatedAt} >= ?
          AND ${DatabaseTables.columnCreatedAt} <= ?
        GROUP BY hr
        ORDER BY hr ASC
      ''', [storeId, startDate.toIso8601String(), endDate.toIso8601String()]);

      return rows
          .map((r) => PeakHourPoint(
                hour: (r['hr'] as num?)?.toInt() ?? 0,
                revenue: (r['rev'] as num?)?.toDouble() ?? 0.0,
                txCount: (r['tx_count'] as num?)?.toInt() ?? 0,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
