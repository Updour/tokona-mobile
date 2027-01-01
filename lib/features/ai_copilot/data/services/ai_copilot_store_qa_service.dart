import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_report_service.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class AiCopilotStoreQaService {
  AiCopilotStoreQaService._();

  static Future<String?> tryAnswer(
    Database db, {
    required String storeId,
    required String query,
    required List<ProductModel> products,
    required List<CustomerModel> customers,
    AiAssistantSettings? aiSettings,
  }) async {
    final lower = query.toLowerCase().trim();
    if (lower.startsWith('jual ') || lower.startsWith('catat ') || lower.startsWith('simpan ')) return null;

    if (lower.contains('fitur') || lower.contains('bisa apa') || lower.contains('panduan') || lower.contains('cara pakai') || lower.contains('menu tokona')) {
      return _answerTokonaFeatures();
    }
    if (lower.contains('rekomendasi harga') || lower.contains('jual berapa') || lower.contains('saran harga') || lower.contains('margin ')) {
      final matched = _matchProducts(lower, products);
      if (matched.isNotEmpty) return _formatPriceAdvice(matched, aiSettings ?? const AiAssistantSettings());
    }

    if (lower.contains('kirim laporan') || lower.contains('share laporan') || (lower.contains('laporan') && lower.contains('wa'))) {
      final summary = await AiCopilotReportService.buildReply(db, storeId: storeId, query: query);
      final encoded = Uri.encodeComponent(summary);
      return '$summary\n\nKirim ke WhatsApp:\nhttps://wa.me/?text=$encoded';
    }
    if (lower.contains('tagih') && (lower.contains('kasbon') || lower.contains('#') || customers.any((c) => lower.contains(c.name.toLowerCase())))) {
      return _buildKasbonWaLink(lower, customers);
    }
    if (lower.contains('saldo') || lower.contains('rekening') || lower.contains('kas toko')) {
      return _answerAccounts(db, storeId);
    }
    if (lower.contains('retur') || lower.contains('refund') || lower.contains('dana tertahan')) {
      return _answerReturns(storeId);
    }
    if (lower.contains('otw') || lower.contains('dikirim') || lower.contains('pre-order') || lower.contains('pesanan aktif')) {
      return _answerActiveOrders(db, storeId);
    }
    if (lower.contains('kasbon') || lower.contains('piutang') || lower.contains('hutang pelanggan')) {
      return _answerKasbon(lower, customers);
    }
    if (lower.contains('stok') || lower.contains('harga') || lower.contains('hpp') || lower.contains('modal') || lower.contains('sisa ') || lower.contains('berapa ') || lower.contains('produk') || lower.contains('barang')) {
      if (_isGeneralCatalogQuery(lower)) {
        return _formatCatalogSummary(products, onlyLowStock: lower.contains('menipis') || lower.contains('habis') || lower.contains('restok'));
      }
      final matched = _matchProducts(lower, products);
      if (matched.isNotEmpty) return _formatProducts(matched);
      if (lower.contains('stok') || lower.contains('produk')) {
        return _formatCatalogSummary(products);
      }
    }
    final direct = _matchProducts(lower, products);
    if (direct.isNotEmpty && lower.split(RegExp(r'\s+')).length <= 4) {
      return _formatProducts(direct);
    }
    return null;
  }

  static bool _isGeneralCatalogQuery(String lower) {
    final tokens = _extractSearchTokens(lower);
    if (tokens.isEmpty) return true;
    return lower.contains('total produk') ||
        lower.contains('semua produk') ||
        lower.contains('semua stok') ||
        lower.contains('jumlah produk') ||
        lower.contains('stok menipis') ||
        lower.contains('stok habis');
  }

  static List<String> _extractSearchTokens(String lower) {
    const stop = {
      'stok', 'stock', 'harga', 'hpp', 'modal', 'cek', 'berapa', 'sisa', 'ada', 'yg', 'yang',
      'dong', 'ya', 'itu', 'ini', 'dan', 'atau', 'di', 'toko', 'produk', 'barang', 'total',
      'semua', 'semuanya', 'jumlah', 'skrg', 'sekarang', 'saat', 'daftar', 'list', 'aja', 'saja',
      'menipis', 'habis', 'kosong', 'terdaftar', 'apa', 'tokona',
    };
    return lower
        .replaceAll(RegExp(r'[@#?,!.]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 2 && !stop.contains(t))
        .toList();
  }

  static List<ProductModel> _matchProducts(String lower, List<ProductModel> products) {
    final tokens = _extractSearchTokens(lower);
    if (tokens.isEmpty) return const [];
    final hits = <ProductModel>[];
    for (final p in products) {
      final name = p.name.toLowerCase();
      final sku = (p.sku ?? '').toLowerCase();
      if (tokens.any((t) => name.contains(t) || sku.contains(t))) hits.add(p);
      if (hits.length >= 6) break;
    }
    return hits;
  }

  static String _formatCatalogSummary(List<ProductModel> products, {bool onlyLowStock = false}) {
    if (products.isEmpty) return 'Belum ada produk terdaftar di toko saat ini.';
    final outCount = products.where((p) => p.stockBase <= 0).length;
    final lowCount = products.where((p) => p.isLowStock && p.stockBase > 0).length;
    final totalAsset = products.fold<double>(0.0, (s, p) => s + (p.stockBase > 0 ? p.stockBase * p.baseCostPrice : 0.0));
    final list = onlyLowStock
        ? products.where((p) => p.stockBase <= 0 || p.isLowStock).toList()
        : products;
    final buf = StringBuffer(
      'Ringkasan Produk & Stok Toko:\n'
      '• Total Produk: ${products.length} item\n'
      '• Aset Stok (HPP): ${CurrencyFormatter.format(totalAsset)}\n'
      '• Stok Menipis: $lowCount | Habis: $outCount\n',
    );
    if (list.isNotEmpty) {
      buf.writeln('\nDaftar Produk:');
      for (final p in list.take(8)) {
        final flag = p.stockBase <= 0 ? ' [HABIS]' : (p.isLowStock ? ' [MENIPIS]' : '');
        buf.writeln('• ${p.name}$flag: ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit} (Jual ${CurrencyFormatter.format(p.baseSellingPrice)})');
      }
      if (list.length > 8) buf.writeln('...dan ${list.length - 8} produk lainnya.');
    }
    return buf.toString().trim();
  }

  static String _answerTokonaFeatures() => [
        'Fitur Lengkap TOKONA POS:',
        '• Kasir POS & Multi-Satuan: Jual ecer/dus/pack, diskon, pembulatan, kasbon, booking, & cetak/share struk.',
        '• Pembelian & Pengiriman: Catat kulakan, Scan Nota AI, lacak resi kurir otomatis, Co-Order, & Retur/Refund.',
        '• Produk & Stok Batch: Pantau stok real-time, HPP otomatis, stok menipis, & harga grosir.',
        '• Laporan & Akuntansi: Omset, Laba Kotor/Bersih, Laba Rugi, Neraca, Arus Kas, Jurnal, Rekonsiliasi, & Ekspor Excel/PDF.',
        '• Pelanggan & WA: Monitor jatuh tempo kasbon, PayLater, & pengingat WhatsApp terjadwal.',
        '• Asisten AI: Tanya stok/omset, catat jual cepat, buat draf restok, & ubah pengaturan.',
      ].join('\n');

  static String _formatProducts(List<ProductModel> items) {
    final buf = StringBuffer('Info Produk & Stok (${items.length}):\n');
    for (final p in items) {
      final status = p.stockBase <= 0 ? ' [HABIS]' : (p.isLowStock ? ' [MENIPIS]' : '');
      buf.writeln('• ${p.name}$status');
      buf.writeln('  Stok: ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit} | Jual: ${CurrencyFormatter.format(p.baseSellingPrice)} | Modal: ${CurrencyFormatter.format(p.baseCostPrice)}');
    }
    return buf.toString().trim();
  }

  static String _formatPriceAdvice(List<ProductModel> items, AiAssistantSettings cfg) {
    final buf = StringBuffer('Rekomendasi Harga (Target Margin ${cfg.targetMarginPct.toStringAsFixed(0)}%):\n');
    for (final p in items) {
      final rec = cfg.suggestSellingPrice(p.baseCostPrice);
      final curMargin = p.baseSellingPrice > 0 ? (((p.baseSellingPrice - p.baseCostPrice) / p.baseSellingPrice) * 100) : 0.0;
      buf.writeln('• ${p.name}');
      buf.writeln('  Modal: ${CurrencyFormatter.format(p.baseCostPrice)} | Jual Sekarang: ${CurrencyFormatter.format(p.baseSellingPrice)} (${curMargin.toStringAsFixed(1)}%)');
      buf.writeln('  Saran Harga: ${CurrencyFormatter.format(rec)}');
    }
    return buf.toString().trim();
  }

  static String _buildKasbonWaLink(String lower, List<CustomerModel> customers) {
    final specific = customers.where((c) => lower.contains(c.name.toLowerCase()) && c.receivableBalance > 0).toList();
    final withDebt = (specific.isNotEmpty ? specific : customers.where((c) => c.receivableBalance > 0).toList())
      ..sort((a, b) => b.receivableBalance.compareTo(a.receivableBalance));
    if (withDebt.isEmpty) return 'Tidak ada pelanggan dengan kasbon aktif untuk ditagih.';
    final c = withDebt.first;
    final msg = 'Halo Kak ${c.name}, kami mengingatkan tagihan kasbon sebesar ${CurrencyFormatter.format(c.receivableBalance)}. Terima kasih.';
    final phone = (c.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final waPhone = phone.startsWith('0') ? '62${phone.substring(1)}' : phone;
    final url = waPhone.isNotEmpty ? 'https://wa.me/$waPhone?text=${Uri.encodeComponent(msg)}' : 'https://wa.me/?text=${Uri.encodeComponent(msg)}';
    return 'Draf Tagihan WA (${c.name} • ${CurrencyFormatter.format(c.receivableBalance)}):\n"$msg"\n\nKetuk untuk kirim WhatsApp:\n$url';
  }

  static String _answerKasbon(String lower, List<CustomerModel> customers) {
    final withDebt = customers.where((c) => c.receivableBalance > 0).toList()
      ..sort((a, b) => b.receivableBalance.compareTo(a.receivableBalance));
    final specific = customers.where((c) => lower.contains(c.name.toLowerCase())).toList();
    final target = specific.isNotEmpty ? specific : withDebt.take(6).toList();
    if (target.isEmpty) return 'Tidak ada catatan kasbon aktif saat ini.';
    final total = withDebt.fold<double>(0.0, (a, c) => a + c.receivableBalance);
    final buf = StringBuffer('Total Kasbon Aktif: ${CurrencyFormatter.format(total)} (${withDebt.length} pelanggan)\n');
    for (final c in target) {
      buf.writeln('• ${c.name}: ${CurrencyFormatter.format(c.receivableBalance)}');
    }
    return buf.toString().trim();
  }

  static Future<String> _answerAccounts(Database db, String storeId) async {
    final rows = await db.query(
      DatabaseTables.paymentAccounts,
      where: '${DatabaseTables.columnAccountStoreId} = ? AND ${DatabaseTables.columnAccountIsActive} = 1',
      whereArgs: [storeId],
    );
    if (rows.isEmpty) return 'Belum ada rekening pembayaran aktif.';
    double total = 0.0;
    final buf = StringBuffer('Saldo Rekening & Kas:\n');
    for (final r in rows) {
      final bal = (r[DatabaseTables.columnAccountCurrentBalance] as num?)?.toDouble() ?? 0.0;
      total += bal;
      buf.writeln('• ${r[DatabaseTables.columnAccountName]}: ${CurrencyFormatter.format(bal)}');
    }
    buf.write('Total Saldo: ${CurrencyFormatter.format(total)}');
    return buf.toString();
  }

  static Future<String> _answerReturns(String storeId) async {
    final pending = await const PurchaseReturnDao().getPendingReturns(storeId);
    if (pending.isEmpty) return 'Tidak ada pengajuan retur/refund yang masih tertahan.';
    final total = pending.fold<double>(0.0, (a, r) => a + r.refundAmount);
    final buf = StringBuffer('Retur & Dana Tertahan (${pending.length} • ${CurrencyFormatter.format(total)}):\n');
    for (final r in pending.take(5)) {
      buf.writeln('• ${r.invoiceNumber} (${r.status.label}): ${CurrencyFormatter.format(r.refundAmount)}');
    }
    return buf.toString().trim();
  }

  static Future<String> _answerActiveOrders(Database db, String storeId) async {
    final rows = await db.query(
      DatabaseTables.purchases,
      where: "${DatabaseTables.columnPurchaseStoreId} = ? AND ${DatabaseTables.columnPurchaseStatus} IN ('pre_order', 'shipping')",
      whereArgs: [storeId],
      orderBy: '${DatabaseTables.columnCreatedAt} DESC',
      limit: 6,
    );
    if (rows.isEmpty) return 'Tidak ada pesanan PO atau sedang dikirim saat ini.';
    final buf = StringBuffer('Pesanan Aktif (${rows.length}):\n');
    for (final r in rows) {
      final st = r[DatabaseTables.columnPurchaseStatus] == 'shipping' ? 'OTW' : 'PO';
      buf.writeln('• ${r[DatabaseTables.columnPurchaseInvoiceNumber]} [$st] • ${r[DatabaseTables.columnPurchasePlatform] ?? "Supplier"}');
    }
    return buf.toString().trim();
  }
}
