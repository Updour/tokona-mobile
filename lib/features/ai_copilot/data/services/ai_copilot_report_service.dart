import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/report/data/daos/report_dao.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';

class AiCopilotReportService {
  AiCopilotReportService._();

  static bool isReportQuery(String lower) {
    final hasMetric = lower.contains('laporan') ||
        lower.contains('omset') ||
        lower.contains('penjualan') ||
        lower.contains('pembelian') ||
        lower.contains('belanja') ||
        lower.contains('laba') ||
        lower.contains('profit') ||
        lower.contains('pendapatan') ||
        lower.contains('rekap') ||
        lower.contains('ringkasan');
    final hasActionPrefix = lower.startsWith('jual ') || lower.startsWith('catat ') || lower.startsWith('simpan ');
    return hasMetric && !hasActionPrefix;
  }

  static ({String label, DateTime start, DateTime end}) resolvePeriod(String lower) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    if (lower.contains('kemarin')) {
      final y = todayStart.subtract(const Duration(days: 1));
      return (label: 'Kemarin', start: y, end: DateTime(y.year, y.month, y.day, 23, 59, 59, 999));
    }
    if (lower.contains('minggu lalu') || lower.contains('pekan lalu')) {
      final thisMon = todayStart.subtract(Duration(days: now.weekday - 1));
      final prevMon = thisMon.subtract(const Duration(days: 7));
      final prevSun = thisMon.subtract(const Duration(milliseconds: 1));
      return (label: 'Minggu Lalu', start: prevMon, end: prevSun);
    }
    if (lower.contains('minggu ini') || lower.contains('pekan ini') || lower.contains('7 hari')) {
      final start = lower.contains('7 hari') ? todayStart.subtract(const Duration(days: 6)) : todayStart.subtract(Duration(days: now.weekday - 1));
      return (label: lower.contains('7 hari') ? '7 Hari Terakhir' : 'Minggu Ini', start: start, end: todayEnd);
    }
    if (lower.contains('bulan lalu')) {
      final firstThisMonth = DateTime(now.year, now.month, 1);
      final firstPrev = DateTime(now.year, now.month - 1, 1);
      final endPrev = firstThisMonth.subtract(const Duration(milliseconds: 1));
      return (label: 'Bulan Lalu', start: firstPrev, end: endPrev);
    }
    if (lower.contains('bulan ini') || lower.contains('30 hari')) {
      final start = lower.contains('30 hari') ? todayStart.subtract(const Duration(days: 29)) : DateTime(now.year, now.month, 1);
      return (label: lower.contains('30 hari') ? '30 Hari Terakhir' : 'Bulan Ini', start: start, end: todayEnd);
    }
    return (label: 'Hari Ini', start: todayStart, end: todayEnd);
  }

  static Future<String> buildReply(
    Database db, {
    required String storeId,
    required String query,
  }) async {
    final lower = query.toLowerCase();
    final period = resolvePeriod(lower);
    final dao = ReportDao();
    final summary = await dao.getSummary(db, storeId: storeId, startDate: period.start, endDate: period.end);
    final expenses = await const StoreExpenseDao().getTotalByPeriod(db, storeId: storeId, startDate: period.start, endDate: period.end);
    final top = await dao.getTopProducts(db, storeId: storeId, startDate: period.start, endDate: period.end, limit: 3);
    final pendingReturns = await const PurchaseReturnDao().getPendingReturns(storeId);
    final netProfit = summary.grossProfit - expenses;

    final focusPurchase = (lower.contains('pembelian') || lower.contains('belanja') || lower.contains('kulakan')) &&
        !lower.contains('penjualan') &&
        !lower.contains('omset') &&
        !lower.contains('laba');
    final focusSales = (lower.contains('penjualan') || lower.contains('omset')) &&
        !lower.contains('pembelian') &&
        !lower.contains('belanja');

    final buf = StringBuffer();
    if (focusPurchase) {
      buf.writeln('Laporan Pembelian (${period.label}):');
      buf.writeln('• Belanja Bersih: ${CurrencyFormatter.format(summary.totalPurchaseSpend)}');
      buf.writeln('• Dana Tertahan / Retur: ${CurrencyFormatter.format(summary.totalPendingRefund)} (${pendingReturns.length} pengajuan retur)');
      buf.writeln('• Valuasi Aset Stok Saat Ini: ${CurrencyFormatter.format(summary.totalStockValuation)}');
    } else if (focusSales) {
      buf.writeln('Laporan Penjualan (${period.label}):');
      buf.writeln('• Omset: ${CurrencyFormatter.format(summary.totalRevenue)} (${summary.transactionCount} transaksi)');
      buf.writeln('• Rata-rata Nota: ${CurrencyFormatter.format(summary.averageBasket)}');
      buf.writeln('• Laba Kotor: ${CurrencyFormatter.format(summary.grossProfit)} (Margin ${summary.profitMargin.toStringAsFixed(1)}%)');
    } else {
      buf.writeln('Ringkasan Laporan (${period.label}):');
      buf.writeln('• Omset Penjualan: ${CurrencyFormatter.format(summary.totalRevenue)} (${summary.transactionCount} nota)');
      buf.writeln('• HPP Modal: ${CurrencyFormatter.format(summary.totalCogs)}');
      buf.writeln('• Laba Kotor: ${CurrencyFormatter.format(summary.grossProfit)} (${summary.profitMargin.toStringAsFixed(1)}%)');
      buf.writeln('• Biaya Operasional: ${CurrencyFormatter.format(expenses)}');
      buf.writeln('• Est. Laba Bersih: ${CurrencyFormatter.format(netProfit)}');
      buf.writeln('• Pembelian Bersih: ${CurrencyFormatter.format(summary.totalPurchaseSpend)}');
      if (summary.totalPendingRefund > 0) {
        buf.writeln('• Dana Tertahan / Retur: ${CurrencyFormatter.format(summary.totalPendingRefund)}');
      }
    }

    if (!focusPurchase && top.isNotEmpty) {
      buf.writeln('\nProduk Terlaris:');
      for (final p in top) {
        buf.writeln('• ${p.productName} (${p.quantitySold.toStringAsFixed(0)} pcs • ${CurrencyFormatter.format(p.revenue)})');
      }
    }
    return buf.toString().trim();
  }
}
