<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class UserSeeder extends Seeder
{
    /**
     * User awal untuk uji coba login. Password semuanya: password
     */
    public function run(): void
    {
        $users = [
            ['name' => 'Budi Santoso', 'email' => 'budi@example.com', 'phone' => '081234567801'],
            ['name' => 'Siti Rahayu', 'email' => 'siti@example.com', 'phone' => '081234567802'],
            ['name' => 'Andi Wijaya', 'email' => 'andi@example.com', 'phone' => '081234567803'],
            ['name' => 'Dewi Lestari', 'email' => 'dewi@example.com', 'phone' => '081234567804'],
        ];

        foreach ($users as $user) {
            // Password otomatis ter-hash oleh cast "hashed" pada model User
            User::updateOrCreate(['email' => $user['email']], [...$user, 'password' => 'password']);
        }
    }
}
