<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Item;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ItemTest extends TestCase
{
    use RefreshDatabase;

    public function test_created_item_response_has_open_status_and_file_url(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $category = Category::firstOrCreate(['name' => 'Lainnya']);
        Sanctum::actingAs($user);

        $response = $this->post('/api/items', [
            'category_id' => $category->id,
            'type' => 'found',
            'title' => 'Dompet ditemukan',
            'description' => 'Dompet warna cokelat.',
            'location' => 'Perpustakaan',
            'date' => now()->toDateString(),
            'image' => UploadedFile::fake()->image('dompet.jpg', 120, 120),
        ], ['Accept' => 'application/json']);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', 'open');

        $item = Item::firstOrFail();
        $this->assertStringEndsWith('/api/files/'.$item->image, $response->json('data.image_url'));
        $this->assertDatabaseHas('items', ['id' => $item->id, 'status' => 'open']);
        Storage::disk('public')->assertExists($item->image);
    }
}
