# ADR 0002: Migrasi ke Supabase Auth + RLS (Rencana Keamanan Cloud)

## Konteks
Saat ini `CloudSyncService` dan `SupabaseBackupService` terhubung langsung ke Postgres Supabase menggunakan kredensial pooler yang tertanam di aplikasi Flutter. Ini praktis untuk tahap pengujian/pribadi, namun **tidak aman untuk rilis publik multi-toko** karena kredensial dapat diekstrak dari APK.

## Langkah Migrasi (Bertahap Tanpa Memutus Data Lama)
1. **Aktifkan Supabase Auth** (email/password) dan hubungkan `auth.uid()` ke tabel `users` / `stores`.
2. **Aktifkan Row-Level Security (RLS)** pada tabel:
   - `tokona_entity_sync`
   - `tokona_cloud_backups`
   - `tokona_audit_sync`
   - `tokona_courier_configs` (read-only untuk user biasa, write khusus admin)
3. **Ganti koneksi `postgres` langsung di client** dengan Supabase REST / PostgREST SDK (`supabase_flutter`) memakai `anonKey` + JWT user.
4. **Hapus password Postgres dari source code** dan lakukan **rotasi password** di dashboard Supabase.
5. **Sertakan backup preferensi aman** (opsional) di profil user per device.
