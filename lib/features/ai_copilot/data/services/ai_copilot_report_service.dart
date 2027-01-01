import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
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

  static Future<String> buildFullStoreSnapshot(
    Database db, {
    required String storeId,
    required List<ProductModel> products,
    required List<CustomerModel> customers,
  }) async {
    final now = DateTime.now();
    final todayS = DateTime(now.year, now.month, now.day);
    final todayE = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final weekS = todayS.subtract(Duration(days: now.weekday - 1));
    final monthS = DateTime(now.year, now.month, 1);

    final dao = ReportDao();
    final expDao = const StoreExpenseDao();
    final results = await Future.wait([
      dao.getSummary(db, storeId: storeId, startDate: todayS, endDate: todayE),
      dao.getSummary(db, storeId: storeId, startDate: weekS, endDate: todayE),
      dao.getSummary(db, storeId: storeId, startDate: monthS, endDate: todayE),
      expDao.getTotalByPeriod(db, storeId: storeId, startDate: monthS, endDate: todayE),
      dao.getTopProducts(db, storeId: storeId, startDate: monthS, endDate: todayE, limit: 5),
      db.query(DatabaseTables.paymentAccounts, where: '${DatabaseTables.columnAccountStoreId} = ? AND ${DatabaseTables.columnAccountIsActive} = 1', whereArgs: [storeId]),
      const PurchaseReturnDao().getPendingReturns(storeId),
    ]);

    final sDay = results[0] as dynamic;
    final sWeek = results[1] as dynamic;
    final sMonth = results[2] as dynamic;
    final expMonth = results[3] as double;
    final topMonth = results[4] as List;
    final accounts = results[5] as List<Map<String, dynamic>>;
    final pendingRet = results[6] as List;

    final buf = StringBuffer();
    buf.writeln('=== DATA LIVE TOKO ===');
    buf.writeln('Hari Ini: Omset ${CurrencyFormatter.format(sDay.totalRevenue)} (${sDay.transactionCount} nota), Laba Kotor ${CurrencyFormatter.format(sDay.grossProfit)}, Pembelian ${CurrencyFormatter.format(sDay.totalPurchaseSpend)}');
    buf.writeln('Minggu Ini: Omset ${CurrencyFormatter.format(sWeek.totalRevenue)} (${sWeek.transactionCount} nota), Laba Kotor ${CurrencyFormatter.format(sWeek.grossProfit)}, Pembelian ${CurrencyFormatter.format(sWeek.totalPurchaseSpend)}');
    buf.writeln('Bulan Ini: Omset ${CurrencyFormatter.format(sMonth.totalRevenue)} (${sMonth.transactionCount} nota), HPP ${CurrencyFormatter.format(sMonth.totalCogs)}, Laba Kotor ${CurrencyFormatter.format(sMonth.grossProfit)} (${sMonth.profitMargin.toStringAsFixed(1)}%), Biaya Operasional ${CurrencyFormatter.format(expMonth)}, Est. Laba Bersih ${CurrencyFormatter.format(sMonth.grossProfit - expMonth)}, Pembelian Bersih ${CurrencyFormatter.format(sMonth.totalPurchaseSpend)}, Valuasi Stok ${CurrencyFormatter.format(sMonth.totalStockValuation)}, Dana Tertahan ${CurrencyFormatter.format(sMonth.totalPendingRefund)} (${pendingRet.length} retur)');

    if (topMonth.isNotEmpty) {
      buf.writeln('Terlaris Bulan Ini: ${topMonth.map((p) => '${p.productName} (${p.quantitySold.toStringAsFixed(0)} pcs, ${CurrencyFormatter.format(p.revenue)})').join('; ')}');
    }
    if (accounts.isNotEmpty) {
      buf.writeln('Saldo Rekening: ${accounts.map((a) => '${a[DatabaseTables.columnAccountName]}: ${CurrencyFormatter.format((a[DatabaseTables.columnAccountCurrentBalance] as num?)?.toDouble() ?? 0)}').join(', ')}');
    }
    final debtCusts = customers.where((c) => c.receivableBalance > 0).toList();
    if (debtCusts.isNotEmpty) {
      buf.writeln('Kasbon Aktif: ${debtCusts.take(10).map((c) => '${c.name}: ${CurrencyFormatter.format(c.receivableBalance)}').join(', ')}');
    }
    if (products.isNotEmpty) {
      buf.writeln('Daftar Produk (${products.length} total, sampel): ${products.take(25).map((p) => '${p.name} [stok:${p.stockBase.toStringAsFixed(0)} ${p.baseUnit}, jual:${p.baseSellingPrice.toInt()}, modal:${p.baseCostPrice.toInt()}]').join('; ')}');
    }
    buf.writeln('=== FITUR LENGKAP TOKONA POS ===');
    buf.writeln('- Kasir POS: Multi-satuan (Pcs/Pack/Dus), harga grosir bertingkat, diskon, pembulatan, kasbon, booking, transfer pending, cetak struk & kirim WA.');
    buf.writeln('- Pembelian & Pengiriman: Scan Nota AI (kamera/galeri), Pre-Order & lacak resi kurir otomatis (J&T Cargo, SPX, JNE, dll), tag akun HP belanja, Co-Order bagi hasil, serta Retur/Refund ala Shopee & TikTok (batas 3 hari & cek stok belum terjual).');
    buf.writeln('- Produk & Stok Batch: HPP FIFO/batch real-time, peringatan stok menipis/habis, import/ekspor.');
    buf.writeln('- Laporan & Akuntansi: Omset, HPP, Laba Kotor & Bersih, Laba Rugi (PPh UMKM), Neraca (Aset/Kewajiban PayLater/Ekuitas), Arus Kas, Jurnal Umum, Rekonsiliasi Bank, & ekspor PDF/Excel.');
    buf.writeln('- Pelanggan & Otomasi WA: Monitor jatuh tempo kasbon & SPayLater, pengingat WA terjadwal, & auto-deteksi notifikasi transfer.');
    buf.writeln('- Asisten AI: Tanya stok/omset, rekomendasi harga jual, catat transaksi cepat, draf belanja restok, & ubah pengaturan toko.');
    return buf.toString();
  }
}
