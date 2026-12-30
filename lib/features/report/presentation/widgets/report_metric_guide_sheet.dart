import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class MetricGuideItem {
  final String key;
  final String title;
  final String meaning;
  final String source;
  final IconData icon;
  final Color color;

  const MetricGuideItem({
    required this.key,
    required this.title,
    required this.meaning,
    required this.source,
    required this.icon,
    required this.color,
  });
}

class ReportMetricGuideSheet extends StatelessWidget {
  final String? highlightKey;

  const ReportMetricGuideSheet({super.key, this.highlightKey});

  static MetricGuideItem? findByKey(String key) {
    for (final it in _items) {
      if (it.key == key) return it;
    }
    return null;
  }

  static Future<void> show(BuildContext context, {String? highlightKey}) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ReportMetricGuideSheet(highlightKey: highlightKey),
      );

  static const _items = [
    MetricGuideItem(
      key: 'omset',
      title: 'Omset Bersih',
      meaning: 'Total nilai penjualan kasir setelah diskon (tidak termasuk nota yang dibatalkan/void).',
      source: 'Sumber: Transaksi Kasir (status aktif)',
      icon: Icons.payments_outlined,
      color: Color(0xFF0D9488),
    ),
    MetricGuideItem(
      key: 'hpp',
      title: 'Total HPP',
      meaning: 'Modal pokok khusus untuk barang yang SUDAH terjual pada periode ini. Dihitung otomatis pakai metode Average atau FIFO sesuai pengaturan di Profile.',
      source: 'Sumber: Modal item terjual / batch FIFO',
      icon: Icons.calculate_outlined,
      color: Color(0xFF64748B),
    ),
    MetricGuideItem(
      key: 'laba',
      title: 'Laba Kotor & Margin',
      meaning: 'Selisih Omset Bersih dikurangi Total HPP. Belum dikurangi biaya operasional toko (listrik, plastik, bensin). Untuk Laba Bersih, cek Analisa Pro & Pengeluaran Toko.',
      source: 'Rumus: Omset Bersih − Total HPP',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF059669),
    ),
    MetricGuideItem(
      key: 'aset_stok',
      title: 'Aset Stok',
      meaning: 'Total nilai modal seluruh barang yang MASIH ada di toko saat ini (belum terjual).',
      source: 'Sumber: Stok riil produk × HPP modal',
      icon: Icons.warehouse_outlined,
      color: Color(0xFF0F766E),
    ),
    MetricGuideItem(
      key: 'belanja',
      title: 'Belanja Masuk',
      meaning: 'Total nilai kulakan yang sudah benar-benar DITERIMA di toko pada periode ini. Pesanan PO atau yang masih di jalan belum dihitung.',
      source: 'Sumber: Pembelian berstatus Diterima',
      icon: Icons.shopping_bag_outlined,
      color: Color(0xFF0284C7),
    ),
    MetricGuideItem(
      key: 'transaksi',
      title: 'Total Transaksi & Rata-rata Nota',
      meaning: 'Jumlah struk kasir yang valid pada periode ini, serta rata-rata nominal belanja per pelanggan.',
      source: 'Rumus Rata-rata: Omset Bersih ÷ Total Transaksi',
      icon: Icons.receipt_long_outlined,
      color: Color(0xFF7C3AED),
    ),
    MetricGuideItem(
      key: 'refund',
      title: 'Dana Tertahan di Rekening',
      meaning: 'Total uang dari pesanan kulakan yang dibatalkan penjual dan masih menunggu pengembalian dana (refund).',
      source: 'Sumber: Pesanan batal / monitor refund',
      icon: Icons.warning_amber_rounded,
      color: Color(0xFFDC2626),
    ),
  ];

  static const _faqs = [
    (
      'Kenapa Belanja Masuk beda dengan Total HPP?',
      'Belanja Masuk mencatat semua stok baru yang datang di periode ini. Total HPP hanya menghitung modal dari barang yang sudah laku terjual ke pembeli.',
    ),
    (
      'Apa bedanya Laba Kotor dan Laba Bersih?',
      'Laba Kotor = Omset − HPP barang terjual. Laba Bersih = Laba Kotor − biaya operasional harian (lihat menu Pengeluaran Toko & Analisa Pro).',
    ),
    (
      'Kapan data Aset Stok berubah?',
      'Bertambah saat pesanan kulakan diterima (status Diterima) atau retur pembeli masuk, dan berkurang setiap ada penjualan kasir.',
    ),
    (
      'Apakah transaksi Menunggu Transfer masuk Arus Kas?',
      'Tidak. Transaksi yang belum dibayar (Menunggu Transfer) baru dihitung sebagai uang masuk setelah ditandai lunas atau otomatis lunas dari notifikasi bank.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final orderedItems = highlightKey == null
        ? _items
        : [
            ..._items.where((it) => it.key == highlightKey),
            ..._items.where((it) => it.key != highlightKey),
          ];

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.help_outline_rounded, color: accent, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Panduan & FAQ Laporan', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('Ketuk item untuk membuka penjelasan', style: TextStyle(fontSize: 11, color: context.textSub)),
                ]),
              ),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 10),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, left: 2),
                      child: Text('PENJELASAN METRIK', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
                    ),
                    ...orderedItems.map((it) => _buildMetricAccordion(context, it, border, accent, highlighted: highlightKey == it.key)),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, left: 2),
                      child: Text('PERTANYAAN UMUM (FAQ)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
                    ),
                    ..._faqs.map((faq) => _buildFaqAccordion(context, faq.$1, faq.$2, border)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricAccordion(BuildContext context, MetricGuideItem it, Color border, Color accent, {required bool highlighted}) {
    final isDark = context.isDark;
    final iconColor = isDark ? Color.lerp(it.color, Colors.white, 0.22)! : it.color;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: highlighted ? it.color.withValues(alpha: isDark ? 0.16 : 0.08) : context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlighted ? it.color.withValues(alpha: 0.55) : border, width: highlighted ? 1.2 : 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: highlighted,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        iconColor: iconColor,
        collapsedIconColor: context.textSub,
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: it.color.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(9)),
          child: Icon(it.icon, size: 16, color: iconColor),
        ),
        title: Text(it.title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
        children: [
          Divider(height: 1, color: border),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(it.meaning, style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.4)),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: border, width: 0.8),
              ),
              child: Text(it.source, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: accent)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqAccordion(BuildContext context, String q, String a, Color border) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: 0.9),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          iconColor: context.textMain,
          collapsedIconColor: context.textSub,
          title: Text(q, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
          children: [
            Divider(height: 1, color: border),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(a, style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.4)),
            ),
          ],
        ),
      );
}
