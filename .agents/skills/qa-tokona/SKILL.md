---
name: qa-tokona
description: Checklist QA pre-release, verifikasi regresi, dan prosedur WIP (Work In Progress) branch/handoff antar laptop untuk project Tokona POS.
---

# QA & WIP Handoff Skill (Tokona POS)

## 1. Checklist QA Teknis (Wajib Sebelum Release)
- Jalankan `/home/who/fvm/versions/3.47.8/bin/flutter analyze` pada semua file yang diubah (**0 error, 0 warning**), dan jalankan `flutter analyze` penuh sebelum commit/push ke `main`.
- Pastikan file baru/diubah tetap `<= 300 LOC` dan memakai import `package:tokona/...`.
- Pastikan tidak ada emoji AI atau komentar bernomor (`// 1. ...`).
- Pastikan `Image.file(...)` memakai `cacheWidth`/`cacheHeight` dan `main.dart` tidak memblokir `runApp()` dengan init berat.
- Pastikan backup SQLite menjalankan `PRAGMA wal_checkpoint(FULL)` dan restore membersihkan `-wal`/`-shm`.
- Jika ada perubahan Kotlin (`.kt`), `AndroidManifest.xml`, atau dependency native (`pubspec.yaml`), wajib full rebuild APK (bukan Hot Reload).
- Build APK dengan `/home/who/fvm/versions/3.47.8/bin/flutter build apk --release`.

## 2. Checklist QA Fungsional di HP (Mode Terang & Gelap)
- **Kasir POS & Pembayaran:**
  - Multi-satuan (`Pcs` vs `Dus`) memotong stok sesuai `conversion_factor`.
  - Switch Mode Checkout (`1 Layar` vs `Pisah Tab`) di Pengaturan berjalan normal.
  - Tambah Bank baru langsung muncul & terpilih di Checkout.
  - Nomor rekening, tombol `Salin`, dan `Kirim Tagihan` WA tampil rapi (walau `holderName` kosong).
  - Booking / Tahan Pesanan dan dialog konfirmasi `Kosongkan Keranjang` berfungsi tanpa overflow.
- **HPP Average & FIFO:**
  - `calculateRounding` tidak diterapkan ke HPP modal.
  - Pembelian `received`, terima PO (`confirmReceived`), penjualan FIFO, dan `voidSale` menjaga `stock_batches` sinkron.
  - Jalankan `Bangun Ulang Batch FIFO` 1x untuk data pembelian lama & cek `Simulasi Average vs FIFO`.
- **Kasbon:**
  - Pelunasan penuh maupun cicilan memperbarui `customers.receivable_balance` dan menandai nota terkait menjadi `KASBON_LUNAS`.
- **Pengiriman & Kurir Dinamis:**
  - `SPX Express`, `J&T Cargo`, `J&T Express` (4 digit HP), dan `Anteraja` (`captchaImg` JSON + auto-lacak 5 kode + respon JSON Array).
  - Filter `Ada Resi` / `Tanpa Resi` & pencarian nomor resi di Pesanan Masuk dan Riwayat Pembelian.
- **OCR & Restok:**
  - Fast-path lokal `< 0,5 detik`, auto-divide `totalOrder / qty`, dan `Scan Banyak Struk (Batch)` menandai duplikat.
- **Backup & Restore:**
  - Backup Lokal & Cloud bersifat **1x per hari** (update timestamp `Last update`).
  - Restore Lokal (selain file hari ini) & Restore Cloud membuat *safety backup* otomatis terlebih dahulu.
- **Laporan & Dashboard:**
  - Dashboard menampilkan strip `Saldo Kas & Bank` + 6 card clean neutral.
  - Laporan memakai `status = 'received'`, `co_order` profit konsisten, dan `Analisa Pro & Arus Kas` tampil benar di mode gelap/terang.

## 3. Prosedur WIP (Work In Progress) & Handoff Antar Laptop
Saat pekerjaan belum selesai dan ingin dilanjutkan nanti / di laptop lain:
1. Buat branch WIP khusus (jangan campur ke `main`):
   ```bash
   git checkout -b wip/<nama-fitur>
   ```
2. Simpan progres dengan pesan jelas dan push ke remote:
   ```bash
   git add .
   git commit -m "wip: <ringkasan progres & sisa todo>"
   git push -u origin wip/<nama-fitur>
   ```
3. Catat di pesan commit atau PR Draft:
   - Apa yang sudah selesai & terverifikasi
   - Apa yang belum selesai / perlu diuji di HP
4. Di laptop lain (saat online), lanjutkan dengan:
   ```bash
   git fetch origin
   git checkout wip/<nama-fitur>
   ```
5. Setelah semua checklist QA di atas lulus, merge branch WIP ke `main`.
