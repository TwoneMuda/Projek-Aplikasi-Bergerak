<?php

namespace Database\Seeders;

use App\Models\Claim;
use App\Models\Item;
use App\Models\User;
use Illuminate\Database\Seeder;

class ClaimSeeder extends Seeder
{
    /**
     * Klaim dummy untuk uji coba pengelolaan klaim.
     */
    public function run(): void
    {
        $claims = [
            [
                'item' => 'HP Samsung ditemukan di Kantin Fakultas Teknik',
                'user' => 'budi@example.com',
                'message' => 'HP itu milik saya, casing bening dan ada goresan kecil di sudut kanan bawah layar.',
                'status' => 'pending',
                'minutes_ago' => 45,
            ],
            [
                'item' => 'Tas ransel hitam tertinggal di ruang kelas 3.2',
                'user' => 'siti@example.com',
                'message' => 'Tas saya ada bordir nama di bagian dalam dan berisi buku catatan statistik.',
                'status' => 'pending',
                'minutes_ago' => 120,
            ],
            [
                'item' => 'Tas ransel hitam tertinggal di ruang kelas 3.2',
                'user' => 'andi@example.com',
                'message' => 'Sepertinya itu tas saya, warnanya hitam dan ada kotak makan di dalamnya.',
                'status' => 'rejected',
                'minutes_ago' => 240,
            ],
        ];

        $items = Item::pluck('id', 'title');
        $users = User::pluck('id', 'email');

        foreach ($claims as $claim) {
            $createdAt = now()->subMinutes($claim['minutes_ago']);

            $record = Claim::firstOrNew([
                'item_id' => $items[$claim['item']],
                'user_id' => $users[$claim['user']],
            ]);

            if (! $record->exists) {
                $record->message = $claim['message'];
                $record->status = $claim['status'];
                $record->created_at = $createdAt;
                $record->updated_at = $createdAt;
                $record->save();
            }
        }
    }
}
