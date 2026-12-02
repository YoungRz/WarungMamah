---

### 2. `frontend/README.md` (Khusus Branch `feature/ui`)
```markdown
# WarungMamah — Mobile App (Flutter)

Aplikasi klien mobile berbasis **Flutter** untuk sistem manajemen dan pemesanan **WarungMamah**, mendukung multi-bahasa (ID/EN) dan tema terang/gelap (*warm theme*).

## Fitur per Role
- **Pemilik (`pemilik`)**:
  - CRUD katalog menu & unggah foto produk (`FormMenuScreen`, maks 5 MB).
  - Kelola status pesanan, isi catatan pesanan (`catatan_karyawan`), dan hapus pesanan.
  - Pantau statistik penjualan (`Hari Ini`, `Bulan Ini`, `Semua`) serta tambah catatan statistik manual.
- **Karyawan (`karyawan`)**:
  - Ubah status ketersediaan menu (`ready` / `habis`).
  - Proses alur status pesanan (`pending` → `dimasak` → `siap` → `diantar` → `selesai` / `dibatalkan`), isi catatan pesanan, dan hapus pesanan.
- **Pembeli (`pembeli`)**:
  - Registrasi, login, dan kelola profil.
  - Jelajah & cari menu berdasarkan kategori, buat pesanan, lihat rincian item bergambar, serta ajukan pembatalan beserta alasan saat pesanan berstatus `pending` atau `dimasak`.

## Teknologi
- Flutter (Dart)
- State Management: `provider` (`AuthProvider`, `MenuProvider`, `PesananProvider`, `LanguageProvider`, `ThemeProvider`)
- HTTP Client & Media: `dio`, `image_picker`, `cached_network_image`

## Instalasi & Menjalankan Aplikasi
1. Ambil seluruh dependensi Flutter:
   ```bash
   flutter pub get
