---
name: perf-android-tokona
description: Checklist performa RAM 2GB, SQLite WAL, dan integrasi Android native (NotificationListenerService, permission, antrean background, dan full rebuild APK) untuk Tokona POS.
---

# Performance & Android Native Checklist — Tokona POS

## 1. Performa Flutter (RAM 2GB & Zero Delay)
- **Non-blocking startup:** Jangan `await` inisialisasi plugin non-kritis (seperti `LocalPushNotificationService.init()`) sebelum `runApp()`. Gunakan `unawaited(...)`.
- **Splash screen cepat:** Jaga minimum delay splash tetap singkat (`<= 500ms`) dan pakai `Future.wait` paralel + timeout aman saat preload data.
- **Image memory safety:** Setiap `Image.file(...)` di list/kartu/preview wajib memakai `cacheWidth` (dan `cacheHeight` untuk thumbnail kotak) plus `gaplessPlayback: true` agar tidak men-decode foto kamera penuh ke RAM.
- **List scrolling:** Gunakan `ListView.builder` / `ListView.separated` untuk daftar dinamis; hindari `BackdropFilter` / `ImageFilter.blur` berat di atas list.
- **Dispose resource:** Selalu `dispose()` `TextEditingController`, `AnimationController`, dan `StreamSubscription`.

## 2. SQLite Lokal & Backup/Restore
- **Index query:** Pastikan kolom filter/urut yang sering dipakai (`store_id`, `created_at`, `status`, `product_id`) memiliki index.
- **WAL safety saat backup:** Jalankan `PRAGMA wal_checkpoint(FULL)` sebelum menyalin file `.db` agar semua transaksi terbaru ikut tersimpan.
- **Sidecar cleanup saat restore:** Setelah `close()` DB dan sebelum menimpa file `.db`, hapus sisa file `-wal` dan `-shm`.
- **Case-insensitive status query:** Gunakan `UPPER(status) != 'VOIDED'` atau konstanta status seragam agar tidak terjadi mismatch huruf besar/kecil.

## 3. Android Native (`NotificationListenerService` & Kotlin)
- **Package allowlist:** Pastikan semua package aplikasi bank, e-wallet, QRIS, dan kurir yang didukung tidak terblokir di `ShopeeNotificationListener.kt`.
- **Antrean saat aplikasi tertutup:** Bila `listenerCallback == null`, simpan notifikasi masuk ke `SharedPreferences` native (`enqueueEvent`) dan kuras (`drainPendingNotifications`) begitu Flutter aktif.
- **Jangan asal rename class listener:** Mengubah nama class `NotificationListenerService` di `AndroidManifest.xml` akan mereset izin Akses Notifikasi yang sudah aktif di HP pengguna.
- **Wajib full rebuild:** Setiap perubahan file `.kt`, `AndroidManifest.xml`, atau dependency native (`pubspec.yaml`) **wajib** di-build & install APK ulang — Hot Reload tidak memuat perubahan native.
- **QC nyata di HP:** Arahkan pengguna memverifikasi izin Akses Notifikasi, optimasi baterai Android, dan log real-time di **Profile → Pengaturan → QC Auto-Lunas Bank**.
