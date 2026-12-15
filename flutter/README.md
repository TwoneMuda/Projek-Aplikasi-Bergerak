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
| Klaim barang | Ajukan klaim dengan bukti, kelola klaim masuk, pantau status di klaim saya | Selesai |
| Profil | Lihat dan ubah data diri, ganti password, pengaturan tema | Selesai |
| Integrasi API | Sambung ke Laravel API | Berikutnya |

## Tangkapan layar

| Beranda | Detail barang |
| --- | --- |
| ![Beranda](docs/screenshots/fitur-1-beranda.jpeg) | ![Detail barang](docs/screenshots/fitur-1-detail.jpeg) |
| **Masuk** | **Daftar akun** |
| ![Masuk](docs/screenshots/fitur-2-masuk.jpeg) | ![Daftar akun](docs/screenshots/fitur-2-daftar.jpeg) |
| **Lapor barang** | **Laporan saya** |
| ![Lapor barang](docs/screenshots/fitur-3-lapor.jpeg) | ![Laporan saya](docs/screenshots/fitur-3-laporan-saya.jpeg) |
| **Ajukan klaim** | **Kelola klaim** |
| ![Ajukan klaim](docs/screenshots/fitur-4-klaim.jpeg) | ![Kelola klaim](docs/screenshots/fitur-4-kelola-klaim.jpeg) |
| **Klaim saya** | **Profil** |
| ![Klaim saya](docs/screenshots/fitur-4-klaim-saya.jpeg) | ![Profil](docs/screenshots/fitur-5-profil.jpeg) |
| **Ubah data diri** | **Ganti password** |
| ![Ubah data diri](docs/screenshots/fitur-5-ubah-profil.jpeg) | ![Ganti password](docs/screenshots/fitur-5-ganti-password.jpeg) |
| **Tampilan gelap** | |
| ![Tampilan gelap](docs/screenshots/fitur-5-tema-gelap.jpeg) | |

## Data demo

Data masih mock dan disimpan lokal di perangkat.

- Email: `budi@example.com`
- Password: `password`

Akun seed lain: `siti@example.com`, `andi@example.com`, `dewi@example.com` (password sama). Akun hasil registrasi, sesi aktif, laporan yang dibuat pengguna, dan data klaim juga tersimpan di perangkat.

Aturan form lapor mengikuti backend: judul maks. 255 karakter, deskripsi maks. 5000 karakter, lokasi maks. 255 karakter, tanggal format `Y-m-d`, serta foto opsional JPG/JPEG/PNG/WEBP maks. 5 MB.

Aturan klaim: klaim hanya bisa diajukan untuk barang temuan berstatus terbuka, tidak bisa mengklaim laporan sendiri, dan satu pengguna hanya punya satu klaim aktif per barang. Pesan klaim maks. 1000 karakter dengan foto bukti opsional (aturan foto sama dengan form lapor). Pelapor bisa menyetujui atau menolak klaim; menyetujui klaim mengubah status barang menjadi Diklaim dan otomatis menolak klaim lain yang masih menunggu.

Contoh data klaim untuk demo:

- Masuk sebagai `budi@example.com`: barang temuan "Kunci motor dengan gantungan biru" miliknya punya 2 klaim (menunggu dari Siti, ditolak dari Andi), sedangkan "Botol minum stainless" menampilkan klaimnya yang masih menunggu.
- Masuk sebagai `siti@example.com`: "Botol minum stainless" miliknya punya klaim menunggu dari Budi.
- Masuk sebagai `dewi@example.com`: belum punya klaim, jadi bisa langsung mencoba mengajukan klaim pada barang temuan yang masih terbuka.

Profil dibuka lewat tombol avatar di beranda. Perubahan data diri (nama maks. 255 karakter, email unik maks. 255 karakter, nomor telepon maks. 20 karakter) dan password (minimal 8 karakter, tidak sama dengan password saat ini) langsung tersimpan di perangkat dan dipakai saat masuk berikutnya. Pilihan tema (Sistem, Terang, Gelap) juga tersimpan di perangkat. Endpoint profil belum tersedia di backend, jadi alur ini masih mock dengan aturan validasi yang sama.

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
  core/
    media/              layanan kamera/galeri, model foto, validasi foto
    storage/            penyimpanan lokal bersama
    theme/              warna dan tema
    utils/              formatter
    widgets/            widget bersama (termasuk pemilih foto)
  features/
    auth/
      data/             repository, mock auth, provider
      domain/           model pengguna dan error autentikasi
      presentation/     halaman masuk, daftar, splash, validator
    claims/
      data/             repository, mock klaim, provider
      domain/           model klaim dan error klaim
      presentation/     ajukan klaim, kelola klaim, klaim saya, validator
    items/
      data/             repository, mock katalog, provider Riverpod
      domain/           model, draft, dan query
      presentation/     halaman beranda, detail, dan widget
    profile/
      data/             pengaturan tema tersimpan
      presentation/     profil, ubah data diri, ganti password, validator
    reports/
      presentation/     form lapor, laporan saya, validator
```

## Teknologi

- Flutter 3.47 / Dart 3.13
- flutter_riverpod
- go_router
- shared_preferences
- image_picker
- intl
