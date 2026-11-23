<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    /**
     * Kategori bawaan. "Lainnya" sengaja ditaruh paling akhir.
     */
    public function run(): void
    {
        $categories = ['Dompet', 'HP', 'Kunci', 'Tas', 'Dokumen', 'Elektronik', 'Lainnya'];

        foreach ($categories as $name) {
            // updateOrCreate = buat jika belum ada, jadi aman dijalankan berulang kali
            Category::updateOrCreate(['name' => $name]);
        }
    }
}
