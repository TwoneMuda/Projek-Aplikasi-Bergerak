# Laporin

Aplikasi pelaporan barang hilang dan temuan untuk lingkungan kampus, dibangun dengan Flutter (Material 3), Riverpod, dan go_router.

## Cara pengembangan

Setiap fitur diselesaikan penuh lebih dulu, mulai dari model, data, tampilan, sampai tes, sebelum lanjut ke fitur berikutnya. Fitur yang belum dikerjakan tidak ditampilkan di aplikasi.

## Status fitur

| Fitur | Cakupan | Status |
| --- | --- | --- |
| Fondasi | Tema, routing, widget dasar | Selesai |
| Beranda & detail barang | Daftar barang, pencarian, filter tipe dan kategori, halaman detail | Selesai |
| Autentikasi | Daftar akun, masuk, sesi, keluar | Berikutnya |
| Lapor barang | Form laporan hilang/temuan, unggah foto, laporan saya | Belum |
| Klaim barang | Ajukan klaim dan pantau status | Belum |
| Profil | Data akun dan pengaturan | Belum |
| Integrasi API | Sambung ke Laravel API | Belum |

## Tangkapan layar

| Beranda | Detail barang |
| --- | --- |
| ![Beranda](docs/screenshots/fitur-1-beranda.jpeg) | ![Detail barang](docs/screenshots/fitur-1-detail.jpeg) |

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

## Struktur

```
lib/
  app/                  konfigurasi aplikasi dan routing
  core/                 tema, formatter, dan widget bersama
  features/
    items/
      data/             repository, mock data, provider Riverpod
      domain/           model dan query
      presentation/     halaman dan widget
```

## Teknologi

- Flutter 3.47 / Dart 3.13
- flutter_riverpod
- go_router
- intl
