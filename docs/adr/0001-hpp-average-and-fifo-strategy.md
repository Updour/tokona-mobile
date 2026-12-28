# ADR-0001: Strategi Perhitungan HPP (Moving Average & FIFO)

- **Status:** Accepted
- **Tanggal:** 2026-12-14

## Konteks
Harga beli barang kulakan sering berubah antar transaksi (misalnya Rp87.000, Rp95.000, lalu Rp81.000). Toko ritel membutuhkan perhitungan HPP yang akurat tanpa membebani kasir saat transaksi.

## Keputusan
1. Menyediakan pengaturan metode HPP per toko (`hppMethod`: `'average'` atau `'fifo'`) di `AppPreferences`.
2. Default menggunakan **Moving Average** (rata-rata tertimbang) untuk kemudahan operasional harian.
3. Opsi **FIFO** disiapkan untuk toko yang ingin melacak laba spesifik per batch pembelian melalui tabel `stock_batches`.
4. Setiap item penjualan (`sale_items`) mengunci `cost_price` pada saat transaksi terjadi agar laporan laba rugi tetap akurat dan tidak perlu dihitung ulang.

## Konsekuensi
- **Positif:** Laporan keuangan (`report_dao.dart`) konsisten untuk kedua metode tanpa perubahan rumus query.
- **Catatan:** Pemilik toko dapat memilih metode sekali di Pengaturan Toko, sementara toggle **"Update HPP?"** di form restok tetap berfungsi sebagai saklar per nota.
