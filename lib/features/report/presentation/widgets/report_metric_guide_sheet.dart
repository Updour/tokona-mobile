import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class _MetricGuideItem {
  final String key;
  final String title;
  final String meaning;
  final String source;
  final IconData icon;
  final Color color;

  const _MetricGuideItem({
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

  static Future<void> show(BuildContext context, {String? highlightKey}) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ReportMetricGuideSheet(highlightKey: highlightKey),
      );

  static const _items = [
    _MetricGuideItem(
      key: 'omset',
      title: 'Omset Bersih',
      meaning: 'Total nilai penjualan kasir setelah diskon (tidak termasuk nota yang dibatalkan/void).',
      source: 'Sumber: Transaksi Kasir (status aktif)',
      icon: Icons.payments_outlined,
      color: Color(0xFF0D9488),
    ),
    _MetricGuideItem(
      key: 'hpp',
      title: 'Total HPP',
      meaning: 'Modal pokok khusus untuk barang yang SUDAH terjual pada periode ini. Dihitung otomatis pakai metode Average atau FIFO sesuai pengaturan di Profile.',
      source: 'Sumber: Modal item terjual / batch FIFO',
      icon: Icons.calculate_outlined,
      color: Color(0xFF64748B),
    ),
    _MetricGuideItem(
      key: 'laba',
      title: 'Laba Kotor & Margin',
      meaning: 'Selisih Omset Bersih dikurangi Total HPP. Belum dikurangi biaya operasional toko (listrik, plastik, bensin). Untuk Laba Bersih, cek Analisa Pro & Pengeluaran Toko.',
      source: 'Rumus: Omset Bersih − Total HPP',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF059669),
    ),
    _MetricGuideItem(
      key: 'aset_stok',
      title: 'Aset Stok',
      meaning: 'Total nilai modal seluruh barang yang MASIH ada di toko saat ini (belum terjual).',
      source: 'Sumber: Sisa stok batch FIFO / stok produk × HPP',
      icon: Icons.warehouse_outlined,
      color: Color(0xFF0F766E),
    ),
    _MetricGuideItem(
      key: 'belanja',
      title: 'Belanja Masuk',
      meaning: 'Total nilai kulakan yang sudah benar-benar DITERIMA di toko pada periode ini. Pesanan PO atau yang masih di jalan belum dihitung.',
      source: 'Sumber: Pembelian berstatus Diterima',
      icon: Icons.shopping_bag_outlined,
      color: Color(0xFF0284C7),
    ),
    _MetricGuideItem(
      key: 'transaksi',
      title: 'Total Transaksi & Rata-rata Nota',
      meaning: 'Jumlah struk kasir yang valid pada periode ini, serta rata-rata nominal belanja per pelanggan.',
      source: 'Rumus Rata-rata: Omset Bersih ÷ Total Transaksi',
      icon: Icons.receipt_long_outlined,
      color: Color(0xFF7C3AED),
    ),
    _MetricGuideItem(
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
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.help_outline_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Panduan & Q&A Laporan', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('Penjelasan angka & sumber datanya', style: TextStyle(fontSize: 11, color: context.textSub)),
                ]),
              ),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  ..._items.map((it) {
                    final highlighted = highlightKey == it.key;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: highlighted ? it.color.withValues(alpha: isDark ? 0.18 : 0.09) : context.subtleBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: highlighted ? it.color.withValues(alpha: 0.65) : border, width: highlighted ? 1.4 : 1),
                      ),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          padding: const EdgeInsets.all(6.5),
                          decoration: BoxDecoration(color: it.color.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(9)),
                          child: Icon(it.icon, size: 16, color: it.color),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(it.title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
                            const SizedBox(height: 3),
                            Text(it.meaning, style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.35)),
                            const SizedBox(height: 4),
                            Text(it.source, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent)),
                          ]),
                        ),
                      ]),
                    );
                  }),
                  const SizedBox(height: 6),
                  Text('Pertanyaan Umum (Q&A)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain)),
                  const SizedBox(height: 8),
                  ..._faqs.map((faq) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(faq.$1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
                          const SizedBox(height: 3),
                          Text(faq.$2, style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.35)),
                        ]),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
