<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // Urutan penting: barang butuh user & kategori yang sudah ada
        $this->call([
            CategorySeeder::class,
            UserSeeder::class,
            ItemSeeder::class,
            ClaimSeeder::class,
        ]);
    }
}
