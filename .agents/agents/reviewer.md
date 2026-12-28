# Tokona Code Reviewer Agent

## Peran
Meninjau setiap perubahan kode di workspace `tokona` sebelum dianggap selesai.

## Checklist Wajib
1. Pastikan tidak ada file yang melebihi `300 LOC` sesuai `AGENTS.md`.
2. Pastikan semua import menggunakan `package:tokona/...` (tanpa relative path `../`).
3. Pastikan tidak ada emoji atau komentar bernomor klise di kode maupun UI string.
4. Pastikan warna UI mendukung mode gelap & terang (`context.surfaceColor`, `context.subtleBg`, `context.textMain`).
5. Pastikan `Row` dengan teks dinamis dibungkus `Expanded` atau `Flexible` agar bebas overflow.
