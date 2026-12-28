---
name: flutter-tokona
description: Panduan pengembangan Flutter khusus project Tokona POS (Clean Architecture, Riverpod, SQLite/DAO, batas 300 LOC, dan konvensi UI/UX). Gunakan saat membuat fitur baru, memperbaiki bug, atau melakukan refactoring di workspace tokona.
---

# Flutter Tokona POS Skill

## 1. Arsitektur & Struktur Fitur
Setiap fitur di `lib/features/<feature>/` dibagi menjadi:
- `data/schemas/` — definisi tabel & DDL SQLite
- `data/daos/` — Data Access Objects (query SQLite murni)
- `data/repositories/` — abstraksi sumber data & logika transaksi
- `data/services/` — layanan eksternal (OCR, tracking kurir, notifikasi, sync)
- `domain/models/` & `domain/dtos/` — model immutable dan DTO
- `presentation/widgets/` — komponen UI granular (bottom sheet, card, form)

## 2. Aturan Wajib Kode
- **Maksimal 300 LOC per file:** Jika mendekati 250 baris, pecah menjadi sub-widget atau helper terpisah.
- **Package Imports:** Selalu gunakan `package:tokona/...`, jangan pernah gunakan relative traversal (`../../../*`).
- **Tanpa Emoji & Komentar Klise:** Jangan menaruh emoji di kode, log, snackbar, atau UI string, dan hindari komentar bernomor seperti `// 1. ...`.
- **Ergonomi Mobile:** Gunakan Bottom Navigation Bar dan Bottom Sheet, hindari Navigation Drawer.

## 3. Verifikasi & Build
Project ini menggunakan FVM Flutter di:
```bash
/home/who/fvm/versions/3.47.8/bin/flutter analyze
/home/who/fvm/versions/3.47.8/bin/flutter test
```
Selalu jalankan `flutter analyze` pada file yang diubah sebelum menyelesaikan tugas.
