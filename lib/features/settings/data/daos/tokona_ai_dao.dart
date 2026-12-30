import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';

class RestockSuggestionItem {
  final String productId;
  final String name;
  final String baseUnit;
  final double currentStock;
  final double avgDailySold;
  final int daysLeft;
  final int suggestedQty;
  final double unitCost;

  const RestockSuggestionItem({
    required this.productId,
    required this.name,
    required this.baseUnit,
    required this.currentStock,
    required this.avgDailySold,
    required this.daysLeft,
    required this.suggestedQty,
    required this.unitCost,
  });

  double get estimatedCost => suggestedQty * unitCost;
}

class UpsellProductHint {
  final String productId;
  final String productName;
  final int pairCount;

  const UpsellProductHint({
    required this.productId,
    required this.productName,
    required this.pairCount,
  });
}

class DailyBriefingData {
  final double todayRevenue;
  final double yesterdayRevenue;
  final int criticalRestockCount;
  final int overdueKasbonCount;
  final int pendingTransferCount;

  const DailyBriefingData({
    required this.todayRevenue,
    required this.yesterdayRevenue,
    required this.criticalRestockCount,
    required this.overdueKasbonCount,
    required this.pendingTransferCount,
  });

  double? get deltaPct => yesterdayRevenue > 0 ? ((todayRevenue - yesterdayRevenue) / yesterdayRevenue) * 100 : null;
}

class TokonaAiDao {
  const TokonaAiDao();

  Future<List<RestockSuggestionItem>> getRestockSuggestions(
    DatabaseExecutor db, {
    required String storeId,
    int horizonDays = 7,
  }) async {
    final cutoff = DateTime.now().subtract(const Duration(days: 30)).toIso8601String();
    final rows = await db.rawQuery('''
      SELECT p.id, p.name, p.base_unit, p.stock_base, p.min_stock_alert, p.base_cost_price,
             COALESCE((
               SELECT SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0))
               FROM ${DatabaseTables.saleItems} si
               INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
               WHERE si.${DatabaseTables.columnSaleItemProductId} = p.id
                 AND UPPER(s.${DatabaseTables.columnSaleStatus}) NOT IN ('VOIDED', 'PENDING_TRANSFER')
                 AND s.${DatabaseTables.columnCreatedAt} >= ?
             ), 0.0) AS sold_30
      FROM ${DatabaseTables.products} p
      WHERE p.${DatabaseTables.columnProductStoreId} = ?
    ''', [cutoff, storeId]);

    final items = <RestockSuggestionItem>[];
    for (final r in rows) {
      final stock = (r['stock_base'] as num?)?.toDouble() ?? 0;
      final minAlert = (r['min_stock_alert'] as num?)?.toDouble() ?? 0;
      final cost = (r['base_cost_price'] as num?)?.toDouble() ?? 0;
      final sold30 = (r['sold_30'] as num?)?.toDouble() ?? 0;
      final avg = sold30 / 30.0;
      final daysLeft = avg > 0 ? (stock / avg).floor() : (stock <= minAlert ? 0 : 999);
      final isUrgent = (avg > 0 && daysLeft <= horizonDays) || (stock <= minAlert && minAlert > 0) || stock <= 0;
      if (!isUrgent) continue;

      final target = avg > 0 ? (avg * 14).ceil() : (minAlert > 0 ? (minAlert * 2).ceil() : 10);
      final suggested = (target - stock).ceil().clamp(1, 9999);
      items.add(RestockSuggestionItem(
        productId: '${r['id']}',
        name: '${r['name'] ?? 'Produk'}',
        baseUnit: '${r['base_unit'] ?? 'Pcs'}',
        currentStock: stock,
        avgDailySold: avg,
        daysLeft: daysLeft,
        suggestedQty: suggested,
        unitCost: cost,
      ));
    }
    items.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return items;
  }

  Future<List<UpsellProductHint>> getFrequentlyBoughtTogether(
    DatabaseExecutor db, {
    required String storeId,
    required List<String> cartProductIds,
    int limit = 3,
  }) async {
    if (cartProductIds.isEmpty) return [];
    final placeholders = List.filled(cartProductIds.length, '?').join(',');
    try {
      final rows = await db.rawQuery('''
        SELECT si2.product_id, p.name, COUNT(DISTINCT si2.sale_id) AS pair_cnt
        FROM ${DatabaseTables.saleItems} si1
        INNER JOIN ${DatabaseTables.saleItems} si2 ON si1.sale_id = si2.sale_id AND si1.product_id != si2.product_id
        INNER JOIN ${DatabaseTables.sales} s ON si1.sale_id = s.id
        INNER JOIN ${DatabaseTables.products} p ON si2.product_id = p.id
        WHERE s.store_id = ?
          AND UPPER(s.status) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND p.stock_base > 0
          AND si1.product_id IN ($placeholders)
          AND si2.product_id NOT IN ($placeholders)
        GROUP BY si2.product_id, p.name
        ORDER BY pair_cnt DESC
        LIMIT ?
      ''', [storeId, ...cartProductIds, ...cartProductIds, limit]);

      return rows
          .map((r) => UpsellProductHint(
                productId: '${r['product_id']}',
                productName: '${r['name'] ?? 'Produk'}',
                pairCount: (r['pair_cnt'] as num?)?.toInt() ?? 0,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<DailyBriefingData> getDailyBriefing(
    DatabaseExecutor db, {
    required String storeId,
    int horizonDays = 7,
  }) async {
    final now = DateTime.now();
    final tStart = DateTime(now.year, now.month, now.day).toIso8601String();
    final tEnd = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();
    final yStart = DateTime(now.year, now.month, now.day - 1).toIso8601String();
    final yEnd = DateTime(now.year, now.month, now.day - 1, 23, 59, 59).toIso8601String();

    double todayRev = 0, yestRev = 0;
    int overdueKasbon = 0, pendingTrf = 0;

    try {
      final r = await db.rawQuery('''
        SELECT COALESCE(SUM(final_amount), 0.0) AS v FROM ${DatabaseTables.sales}
        WHERE store_id = ? AND UPPER(status) NOT IN ('VOIDED', 'PENDING_TRANSFER') AND created_at >= ? AND created_at <= ?
      ''', [storeId, tStart, tEnd]);
      todayRev = (r.first['v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery('''
        SELECT COALESCE(SUM(final_amount), 0.0) AS v FROM ${DatabaseTables.sales}
        WHERE store_id = ? AND UPPER(status) NOT IN ('VOIDED', 'PENDING_TRANSFER') AND created_at >= ? AND created_at <= ?
      ''', [storeId, yStart, yEnd]);
      yestRev = (r.first['v'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery('''
        SELECT COUNT(id) AS c FROM ${DatabaseTables.sales}
        WHERE store_id = ? AND UPPER(payment_method) = 'KASBON' AND UPPER(status) NOT IN ('VOIDED', 'PENDING_TRANSFER')
          AND due_date IS NOT NULL AND due_date < ?
      ''', [storeId, now.toIso8601String()]);
      overdueKasbon = (r.first['c'] as num?)?.toInt() ?? 0;
    } catch (_) {}

    try {
      final r = await db.rawQuery('''
        SELECT COUNT(id) AS c FROM ${DatabaseTables.sales}
        WHERE store_id = ? AND UPPER(status) = 'PENDING_TRANSFER'
      ''', [storeId]);
      pendingTrf = (r.first['c'] as num?)?.toInt() ?? 0;
    } catch (_) {}

    final restock = await getRestockSuggestions(db, storeId: storeId, horizonDays: horizonDays);
    return DailyBriefingData(
      todayRevenue: todayRev,
      yesterdayRevenue: yestRev,
      criticalRestockCount: restock.length,
      overdueKasbonCount: overdueKasbon,
      pendingTransferCount: pendingTrf,
    );
  }

  static ({String label, String level}) scoreKasbon({required int overdueCount, required double unpaidAmount}) {
    if (overdueCount >= 2 || unpaidAmount >= 500000) return (label: 'Perlu Pengingat', level: 'high');
    if (overdueCount == 1) return (label: 'Telat Ringan', level: 'mid');
    return (label: 'Lancar', level: 'ok');
  }

  static String buildKasbonWaDraft({required String customerName, required double amount, required String tone}) {
    final amt = 'Rp${amount.toStringAsFixed(0)}';
    return switch (tone) {
      'tegas' => 'Halo $customerName, mohon segera melunasi tagihan kasbon sebesar $amt yang sudah melewati jatuh tempo. Terima kasih.',
      'pengingat' => 'Halo $customerName, sekadar mengingatkan tagihan belanja sebesar $amt di toko kami sudah mendekati/melewati jatuh tempo. Bisa dikonfirmasi bila sudah transfer ya.',
      _ => 'Halo Kak $customerName, semoga sehat selalu. Mengingatkan tagihan belanja di toko kami sebesar $amt. Jika ada kendala kabari kami ya, terima kasih.',
    };
  }
}
