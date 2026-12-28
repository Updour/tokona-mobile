---
name: ponytail-uiux-pro
description: Checklist gabungan Ponytail (anti over-engineering, YAGNI, reuse-first) dan UI/UX Pro Max (design token, kontras dark/light, ergonomi mobile, ramah user awam, performa RAM 2GB) untuk pengembangan Flutter Tokona POS.
---

# Ponytail + UI/UX Pro Checklist (Tokona POS)

## A. Ponytail — Minimalism & Anti-Bloat
Sebelum menulis kode baru atau menambah package:
1. **Perlu ada?** Lewati abstraksi, flag, atau wrapper yang belum benar-benar diminta.
2. **Sudah ada di codebase?** Cari DAO, service, widget, atau utilitas di `lib/core/` dan `lib/features/` terlebih dulu.
3. **Cukup pakai stdlib / Flutter native?** Utamakan widget & API bawaan daripada library eksternal.
4. **Sudah ada di `pubspec.yaml`?** Reuse dependency yang sudah terpasang.
5. **Tetap jaga yang kritis:** Jangan memotong validasi input, transaksi SQLite (`db.transaction`), `try/catch` yang jelas, error state, atau kontrol akses (RBAC).

## B. UI/UX Pro — Design System & Mobile Ergonomics
- **Dark & Light Mode Safe:** Gunakan `context.surfaceColor`, `context.subtleBg`, `context.textMain`, `context.textSub`, `AppColors`, dan `AppTypography`. Hindari `Colors.white` / `Colors.black` hardcoded pada teks atau background card.
- **Anti Generic AI UI:** Hindari gradasi ungu/pink berlebihan, bayangan tebal, dan teks promosi klise. Pertahankan tampilan bersih, kontras jelas, dan hierarki tipografi yang tegas.
- **Touch Target & Keyboard Safety:**
  - Tombol aksi utama minimal setara 44x44dp.
  - Bottom sheet wajib memperhitungkan `SafeArea(top: false)` dan `MediaQuery.of(context).viewInsets.bottom`.
  - Gunakan `maxLines` + `TextOverflow.ellipsis` atau `Flexible`/`Expanded` untuk mencegah `RenderFlex overflowed`.
- **State Lengkap:** Setiap layar/sheet asinkron harus punya state `loading`, `empty`, dan `error` dengan tombol coba lagi.
- **Bahasa Orang Awam:** Pakai istilah toko sehari-hari yang jelas. Field teknis (URL API, JSON, Headers, Mapping) wajib disembunyikan di balik toggle `Mode Lanjutan (Admin)`.

## C. Tambahan Khusus Tokona POS
- **Performa HP RAM 2GB:** Gunakan `ListView.builder`, dispose semua `TextEditingController`, hindari blokir splash screen, dan gunakan cache ringan.
- **Integritas Data & HPP:**
  - Jangan pernah menerapkan pembulatan harga jual kasir ke HPP modal.
  - Pastikan `stock_batches` ikut diperbarui saat pembelian diterima, penjualan mode FIFO, void penjualan, dan rebuild batch (`status = 'received'`).
- **Offline-First:** Semua aksi inti harus tetap aman tanpa internet; sync ke Supabase bersifat best-effort dengan pesan status yang jujur.
- **Batas File & Import:** Tetap patuhi `<= 300 LOC` per file dan gunakan `package:tokona/...`.
