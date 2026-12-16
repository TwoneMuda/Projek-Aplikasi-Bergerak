<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class FileTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_file_is_served_with_cors_header(): void
    {
        Storage::fake('public');
        $path = UploadedFile::fake()->image('contoh.jpg', 20, 20)->store('items', 'public');

        $this->withHeaders(['Origin' => 'http://127.0.0.1:8080'])
            ->get('/api/files/'.$path)
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*')
            ->assertHeader('Content-Type', 'image/jpeg');
    }

    public function test_missing_file_returns_not_found(): void
    {
        Storage::fake('public');

        $this->getJson('/api/files/items/tidak-ada.jpg')->assertStatus(404);
    }
}
