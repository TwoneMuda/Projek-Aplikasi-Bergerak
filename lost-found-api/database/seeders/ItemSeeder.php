<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Item;
use App\Models\User;
use Illuminate\Database\Seeder;

class ItemSeeder extends Seeder
{
    /**
     * Barang dummy untuk uji coba. Tanggal dihitung mundur dari hari ini
     * supaya datanya tetap masuk akal kapan pun seeder ini dijalankan.
     */
    public function run(): void
    {
        $items = [
            [
                'user' => 'budi@example.com', 'category' => 'Dompet', 'type' => 'lost', 'status' => 'open', 'days_ago' => 3,
                'title' => 'Dompet kulit hitam hilang di Perpustakaan Pusat',
                'description' => 'Dompet warna hitam berisi KTM, SIM, dan uang tunai. Terakhir terlihat di lantai 2 dekat rak buku referensi.',
                'location' => 'Perpustakaan Pusat Kampus',
            ],
            [
                'user' => 'siti@example.com', 'category' => 'HP', 'type' => 'found', 'status' => 'open', 'days_ago' => 1,
                'title' => 'HP Samsung ditemukan di Kantin Fakultas Teknik',
                'description' => 'HP berwarna putih dengan casing bening ditemukan di meja nomor 5. Layarnya terkunci, hubungi saya untuk verifikasi.',
                'location' => 'Kantin Fakultas Teknik',
            ],
            [
                'user' => 'andi@example.com', 'category' => 'Kunci', 'type' => 'lost', 'status' => 'open', 'days_ago' => 2,
                'title' => 'Kunci motor hilang di parkiran Gedung D',
                'description' => 'Gantungan kunci motor dengan keychain berbentuk beruang, terakhir dipakai sekitar jam 7 pagi.',
                'location' => 'Parkiran Gedung D',
            ],
            [
                'user' => 'dewi@example.com', 'category' => 'Tas', 'type' => 'found', 'status' => 'open', 'days_ago' => 4,
                'title' => 'Tas ransel hitam tertinggal di ruang kelas 3.2',
                'description' => 'Tas ransel hitam berisi buku catatan dan kotak makan, ditemukan setelah kelas sore selesai.',
                'location' => 'Gedung Fakultas Teknik Lantai 3',
            ],
            [
                'user' => 'andi@example.com', 'category' => 'Dokumen', 'type' => 'lost', 'status' => 'open', 'days_ago' => 6,
                'title' => 'Dompet kecil berisi KTP hilang di Stasiun Kota',
                'description' => 'Dompet kecil berisi KTP dan kartu BPJS, kemungkinan jatuh saat naik KRL dari Stasiun Kota.',
                'location' => 'Stasiun Kota',
            ],
            [
                'user' => 'siti@example.com', 'category' => 'Elektronik', 'type' => 'found', 'status' => 'claimed', 'days_ago' => 5,
                'title' => 'Charger laptop tertinggal di ruang komputer',
                'description' => 'Charger laptop warna hitam dengan kabel gulung, ditemukan di meja komputer nomor 14.',
                'location' => 'Ruang Komputer Laboratorium 2',
            ],
            [
                'user' => 'dewi@example.com', 'category' => 'HP', 'type' => 'lost', 'status' => 'open', 'days_ago' => 7,
                'title' => 'HP hilang di Mall Plaza',
                'description' => 'HP berwarna hitam dengan casing transparan dan stiker bulat di dekat kamera belakang.',
                'location' => 'Mall Plaza Kota, Lantai 2',
            ],
            [
                'user' => 'budi@example.com', 'category' => 'Dokumen', 'type' => 'found', 'status' => 'returned', 'days_ago' => 10,
                'title' => 'Ijazah ditemukan di halte bus depan kampus',
                'description' => 'Ijazah di dalam map coklat tertinggal di kursi halte bus. Sudah dikembalikan ke pemiliknya.',
                'location' => 'Halte Bus Depan Kampus',
            ],
            [
                'user' => 'siti@example.com', 'category' => 'Elektronik', 'type' => 'lost', 'status' => 'open', 'days_ago' => 2,
                'title' => 'Earphone hilang di ruang gym',
                'description' => 'Earphone warna hitam dengan tempat pengisian berwarna putih, terakhir terlihat di loker nomor 12.',
                'location' => 'Gym Kampus',
            ],
            [
                'user' => 'dewi@example.com', 'category' => 'Dompet', 'type' => 'found', 'status' => 'open', 'days_ago' => 1,
                'title' => 'Dompet wanita ditemukan di toilet Gedung B',
                'description' => 'Dompet warna coklat berisi beberapa kartu ATM. Identitas pemilik bisa diverifikasi lewat kartu di dalamnya.',
                'location' => 'Toilet Lantai 1 Gedung B',
            ],
            [
                'user' => 'budi@example.com', 'category' => 'Lainnya', 'type' => 'lost', 'status' => 'open', 'days_ago' => 8,
                'title' => 'Botol minum hilang di lapangan basket',
                'description' => 'Botol minum warna hijau dengan stiker klub basket di bagian tengahnya.',
                'location' => 'Lapangan Basket Kampus',
            ],
            [
                'user' => 'andi@example.com', 'category' => 'Tas', 'type' => 'lost', 'status' => 'claimed', 'days_ago' => 9,
                'title' => 'Tas laptop hitam tertinggal di kendaraan online',
                'description' => 'Tas laptop hitam berisi charger dan mouse, kemungkinan tertinggal di kursi belakang mobil.',
                'location' => 'Jalan Merdeka',
            ],
            [
                'user' => 'siti@example.com', 'category' => 'Kunci', 'type' => 'found', 'status' => 'open', 'days_ago' => 3,
                'title' => 'Kunci mobil ditemukan di parkir basement mall',
                'description' => 'Kunci mobil dengan remote berwarna hitam, ditemukan di dekat lift parkiran basement.',
                'location' => 'Parkir Basement Mall Plaza',
            ],
            [
                'user' => 'dewi@example.com', 'category' => 'Elektronik', 'type' => 'found', 'status' => 'open', 'days_ago' => 5,
                'title' => 'Power bank tertinggal di ruang baca',
                'description' => 'Power bank warna putih dengan kapasitas 10.000 mAh, ditemukan di meja baca nomor 7.',
                'location' => 'Ruang Baca Perpustakaan',
            ],
            [
                'user' => 'budi@example.com', 'category' => 'Lainnya', 'type' => 'lost', 'status' => 'open', 'days_ago' => 4,
                'title' => 'Payung lipat hilang di Aula Utama',
                'description' => 'Payung lipat warna biru tua dengan gagang kayu, kemungkinan tertinggal di tempat duduk baris belakang.',
                'location' => 'Aula Utama Kampus',
            ],
        ];

        // Ambil id user berdasarkan email dan id kategori berdasarkan nama
        $users = User::pluck('id', 'email');
        $categories = Category::pluck('id', 'name');

        foreach ($items as $index => $item) {
            $createdAt = now()->subMinutes($index * 7);

            Item::updateOrCreate(
                ['title' => $item['title']],
                [
                    'user_id' => $users[$item['user']],
                    'category_id' => $categories[$item['category']],
                    'type' => $item['type'],
                    'description' => $item['description'],
                    'location' => $item['location'],
                    'date' => now()->subDays($item['days_ago'])->toDateString(),
                    'status' => $item['status'],
                    // Waktu dibuat diberi jarak supaya urutan "terbaru" selalu konsisten
                    'created_at' => $createdAt,
                    'updated_at' => $createdAt,
                ],
            );
        }
    }
}
