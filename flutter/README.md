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
| Lapor barang | Form laporan hilang/temuan, unggah foto, laporan saya | Berikutnya |
| Klaim barang | Ajukan klaim dan pantau status | Belum |
| Profil | Data akun dan pengaturan | Belum |
| Integrasi API | Sambung ke Laravel API | Belum |

## Tangkapan layar

| Beranda | Detail barang |
| --- | --- |
| ![Beranda](docs/screenshots/fitur-1-beranda.jpeg) | ![Detail barang](docs/screenshots/fitur-1-detail.jpeg) |
| **Masuk** | **Daftar akun** |
| ![Masuk](docs/screenshots/fitur-2-masuk.jpeg) | ![Daftar akun](docs/screenshots/fitur-2-daftar.jpeg) |

## Akun demo

Data autentikasi masih mock dan disimpan lokal di perangkat.

- Email: `budi@example.com`
- Password: `password`

Akun seed lain: `siti@example.com`, `andi@example.com`, `dewi@example.com` (password sama). Akun hasil registrasi juga tersimpan di perangkat.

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
  core/                 tema, formatter, dan widget bersama
  features/
    auth/
      data/             repository, mock auth, penyimpanan sesi, provider
      domain/           model pengguna dan error autentikasi
      presentation/     halaman masuk, daftar, splash, lembar akun, validator
    items/
      data/             repository, mock data, provider Riverpod
      domain/           model dan query
      presentation/     halaman dan widget
```

## Teknologi

- Flutter 3.47 / Dart 3.13
- flutter_riverpod
- go_router
- shared_preferences
- intl
