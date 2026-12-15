# Laporin

Aplikasi pelaporan barang hilang dan temuan untuk lingkungan kampus, dibangun dengan Flutter (Material 3), Riverpod, dan go_router.

## Cara pengembangan

Setiap fitur diselesaikan penuh lebih dulu, mulai dari model, data, tampilan, sampai tes, sebelum lanjut ke fitur berikutnya. Fitur yang belum dikerjakan tidak ditampilkan di aplikasi.

## Status fitur

| Fitur | Cakupan | Status |
| --- | --- | --- |
| Fondasi | Tema, routing, widget dasar | Selesai |
| Autentikasi | Daftar akun, masuk, sesi tersimpan, keluar | Selesai |
| Beranda & detail barang | Daftar barang, pencarian, filter tipe dan kategori, halaman detail | Selesai |
| Lapor barang | Form laporan hilang/temuan, unggah foto, laporan saya | Selesai |
| Klaim barang | Ajukan klaim dan pantau status | Berikutnya |
| Profil | Data akun dan pengaturan | Belum |
| Integrasi API | Sambung ke Laravel API | Belum |

## Tangkapan layar

| Beranda | Detail barang |
| --- | --- |
| ![Beranda](docs/screenshots/fitur-1-beranda.jpeg) | ![Detail barang](docs/screenshots/fitur-1-detail.jpeg) |
| **Masuk** | **Daftar akun** |
| ![Masuk](docs/screenshots/fitur-2-masuk.jpeg) | ![Daftar akun](docs/screenshots/fitur-2-daftar.jpeg) |
| **Lapor barang** | **Laporan saya** |
| ![Lapor barang](docs/screenshots/fitur-3-lapor.jpeg) | ![Laporan saya](docs/screenshots/fitur-3-laporan-saya.jpeg) |

## Data demo

Data masih mock dan disimpan lokal di perangkat.

- Email: `budi@example.com`
- Password: `password`

Akun seed lain: `siti@example.com`, `andi@example.com`, `dewi@example.com` (password sama). Akun hasil registrasi, sesi aktif, dan laporan yang dibuat pengguna juga tersimpan di perangkat.

Aturan form lapor mengikuti backend: judul maks. 255 karakter, deskripsi maks. 5000 karakter, lokasi maks. 255 karakter, tanggal format `Y-m-d`, serta foto opsional JPG/JPEG/PNG/WEBP maks. 5 MB.

## Menjalankan

```sh
flutter pub get
flutter run
```

Preview lewat browser (tanpa Android SDK):

```sh
flutter run -d web-server --web-port 8080
```

Build APK (membutuhkan Android SDK):

```sh
flutter build apk --release
```

## Pengujian

```sh
flutter analyze
flutter test
```

## Struktur

```
lib/
  app/                  konfigurasi aplikasi, routing, dan penjaga sesi
  core/                 tema, formatter, penyimpanan, dan widget bersama
  features/
    auth/
      data/             repository, mock auth, provider
      domain/           model pengguna dan error autentikasi
      presentation/     halaman masuk, daftar, splash, lembar akun, validator
    items/
      data/             repository, mock katalog, provider Riverpod
      domain/           model, draft, dan query
      presentation/     halaman beranda, detail, dan widget
    reports/
      data/             layanan pemilih foto dan provider
      domain/           model foto terpilih
      presentation/     form lapor, laporan saya, validator
```

## Teknologi

- Flutter 3.47 / Dart 3.13
- flutter_riverpod
- go_router
- shared_preferences
- image_picker
- intl
