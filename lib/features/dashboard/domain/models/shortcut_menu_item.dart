import 'package:flutter/material.dart';

class ShortcutMenuItem {
  final String id;
  final String label;
  final String category;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String description;

  const ShortcutMenuItem({
    required this.id,
    required this.label,
    required this.category,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.description,
  });
}

class AppShortcutRegistry {
  AppShortcutRegistry._();

  static const List<String> defaultPinnedIds = [
    'kasir',
    'laba_rugi',
    'jatuh_tempo',
    'riwayat_kulakan',
    'katalog',
    'tambah_produk',
    'restok',
  ];

  static const List<ShortcutMenuItem> all = [
    // --- Kategori Kasir & Penjualan ---
    ShortcutMenuItem(
      id: 'kasir',
      label: 'Kasir POS',
      category: 'Kasir & Penjualan',
      icon: Icons.point_of_sale_rounded,
      iconColor: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
      description: 'Transaksi kasir langsung',
    ),
    ShortcutMenuItem(
      id: 'jadwal_wa',
      label: 'Jadwal & WA',
      category: 'Kasir & Penjualan',
      icon: Icons.schedule_send_rounded,
      iconColor: Color(0xFF059669),
      bgColor: Color(0xFFECFDF5),
      description: 'Pengingat WA & jadwal',
    ),
    ShortcutMenuItem(
      id: 'jatuh_tempo',
      label: 'Jatuh Tempo',
      category: 'Kasir & Penjualan',
      icon: Icons.event_busy_rounded,
      iconColor: Color(0xFFDC2626),
      bgColor: Color(0xFFFEE2E2),
      description: 'Monitor kasbon tempo',
    ),
    ShortcutMenuItem(
      id: 'pesanan_masuk',
      label: 'Order',
      category: 'Kasir & Penjualan',
      icon: Icons.local_shipping_rounded,
      iconColor: Color(0xFFEA580C),
      bgColor: Color(0xFFFFEDD5),
      description: 'Pesanan & pre-order',
    ),
    ShortcutMenuItem(
      id: 'riwayat_transaksi',
      label: 'Riwayat Kasir',
      category: 'Kasir & Penjualan',
      icon: Icons.receipt_long_rounded,
      iconColor: Color(0xFF2563EB),
      bgColor: Color(0xFFEFF6FF),
      description: 'Nota & cetak struk',
    ),
    ShortcutMenuItem(
      id: 'tutup_toko',
      label: 'Tutup Toko',
      category: 'Kasir & Penjualan',
      icon: Icons.store_mall_directory_rounded,
      iconColor: Color(0xFF4338CA),
      bgColor: Color(0xFFEEF2FF),
      description: 'Rekap kas & tutup sesi',
    ),

    // --- Kategori Produk & Inventaris ---
    ShortcutMenuItem(
      id: 'katalog',
      label: 'Katalog',
      category: 'Produk & Inventaris',
      icon: Icons.inventory_2_rounded,
      iconColor: Color(0xFF6366F1),
      bgColor: Color(0xFFEEF2FF),
      description: 'Stok & harga produk',
    ),
    ShortcutMenuItem(
      id: 'tambah_produk',
      label: 'Produk',
      category: 'Produk & Inventaris',
      icon: Icons.add_circle_outline_rounded,
      iconColor: Color(0xFF0D9488),
      bgColor: Color(0xFFCCFBF1),
      description: 'Tambah produk baru',
    ),
    ShortcutMenuItem(
      id: 'restok',
      label: 'Restok',
      category: 'Produk & Inventaris',
      icon: Icons.add_shopping_cart_rounded,
      iconColor: Color(0xFF0284C7),
      bgColor: Color(0xFFE0F2FE),
      description: 'Kulakan dari supplier',
    ),
    ShortcutMenuItem(
      id: 'kategori',
      label: 'Kategori',
      category: 'Produk & Inventaris',
      icon: Icons.category_rounded,
      iconColor: Color(0xFF7C3AED),
      bgColor: Color(0xFFF5F3FF),
      description: 'Kelola kategori produk',
    ),
    ShortcutMenuItem(
      id: 'riwayat_kulakan',
      label: 'Log Pembelian',
      category: 'Produk & Inventaris',
      icon: Icons.history_rounded,
      iconColor: Color(0xFF0891B2),
      bgColor: Color(0xFFECFEFF),
      description: 'Riwayat faktur kulakan',
    ),
    ShortcutMenuItem(
      id: 'stok_perangkat',
      label: 'Multi Perangkat',
      category: 'Produk & Inventaris',
      icon: Icons.devices_rounded,
      iconColor: Color(0xFF475569),
      bgColor: Color(0xFFF1F5F9),
      description: 'Stok per perangkat',
    ),

    ShortcutMenuItem(
      id: 'dana_refund',
      label: 'Dana Refund',
      category: 'Produk & Inventaris',
      icon: Icons.currency_exchange_rounded,
      iconColor: Color(0xFFE11D48),
      bgColor: Color(0xFFFFE4E6),
      description: 'Monitor retur & refund',
    ),
    ShortcutMenuItem(
      id: 'stock_opname',
      label: 'Stock Opname',
      category: 'Produk & Inventaris',
      icon: Icons.fact_check_outlined,
      iconColor: Color(0xFF0D9488),
      bgColor: Color(0xFFCCFBF1),
      description: 'Sesuaikan stok fisik',
    ),
    ShortcutMenuItem(
      id: 'hp_belanja',
      label: 'Akun Belanja',
      category: 'Produk & Inventaris',
      icon: Icons.phone_android_rounded,
      iconColor: Color(0xFF0D9488),
      bgColor: Color(0xFFCCFBF1),
      description: 'Kelola akun marketplace pengadaan stok',
    ),

    // --- Kategori Keuangan & Laporan ---
    ShortcutMenuItem(
      id: 'laba_rugi',
      label: 'Laba Rugi',
      category: 'Keuangan & Laporan',
      icon: Icons.insights_rounded,
      iconColor: Color(0xFF8B5CF6),
      bgColor: Color(0xFFEDE9FE),
      description: 'Analisis omzet, margin keuntungan, & laporan toko',
    ),
    ShortcutMenuItem(
      id: 'biaya_toko',
      label: 'Biaya Toko',
      category: 'Keuangan & Laporan',
      icon: Icons.receipt_long_outlined,
      iconColor: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
      description: 'Plastik, bensin, gaji, dll',
    ),
    ShortcutMenuItem(
      id: 'modal_toko',
      label: 'Modal Toko',
      category: 'Keuangan & Laporan',
      icon: Icons.account_balance_wallet_rounded,
      iconColor: Color(0xFF16A34A),
      bgColor: Color(0xFFDCFCE7),
      description: 'Kelola catatan modal awal & penarikan kas',
    ),
    ShortcutMenuItem(
      id: 'rekening_bayar',
      label: 'Metode Bayar',
      category: 'Keuangan & Laporan',
      icon: Icons.credit_card_rounded,
      iconColor: Color(0xFF0284C7),
      bgColor: Color(0xFFE0F2FE),
      description: 'Daftar nomor rekening bank & QRIS toko',
    ),
    ShortcutMenuItem(
      id: 'tagihan_paylater',
      label: 'Tagihan Paylater',
      category: 'Keuangan & Laporan',
      icon: Icons.credit_card_rounded,
      iconColor: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
      description: 'Pantau belanja modal Paylater & jatuh tempo tgl 1',
    ),
    ShortcutMenuItem(
      id: 'cadangan',
      label: 'Cadangan Data',
      category: 'Keuangan & Laporan',
      icon: Icons.cloud_sync_rounded,
      iconColor: Color(0xFF0F766E),
      bgColor: Color(0xFFE6FFFA),
      description: 'Cadangkan database ke Cloud atau Lokal',
    ),

    // --- Kategori Pelanggan & Relasi ---
    ShortcutMenuItem(
      id: 'daftar_pelanggan',
      label: 'Pelanggan',
      category: 'Pelanggan & Relasi',
      icon: Icons.people_alt_rounded,
      iconColor: Color(0xFFD97706),
      bgColor: Color(0xFFFEF3C7),
      description: 'Buku pelanggan, saldo kasbon, & riwayat belanja',
    ),
    ShortcutMenuItem(
      id: 'daftar_supplier',
      label: 'Supplier',
      category: 'Pelanggan & Relasi',
      icon: Icons.local_shipping_outlined,
      iconColor: Color(0xFF64748B),
      bgColor: Color(0xFFF8FAFC),
      description: 'Daftar mitra distributor & pemasok barang',
    ),
    ShortcutMenuItem(
      id: 'printer_struk',
      label: 'Printer Struk',
      category: 'Pelanggan & Relasi',
      icon: Icons.print_rounded,
      iconColor: Color(0xFF4F46E5),
      bgColor: Color(0xFFEEF2FF),
      description: 'Atur format cetak struk kasir, ukuran kertas & template ESC/POS',
    ),
    ShortcutMenuItem(
      id: 'pengaturan_dinamis',
      label: 'Pengaturan',
      category: 'Pelanggan & Relasi',
      icon: Icons.tune_rounded,
      iconColor: Color(0xFF0D9488),
      bgColor: Color(0xFFCCFBF1),
      description: 'Atur notifikasi, pengiriman, stok default & template WA',
    ),
  ];

  static ShortcutMenuItem? findById(String id) {
    try {
      return all.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }
}

