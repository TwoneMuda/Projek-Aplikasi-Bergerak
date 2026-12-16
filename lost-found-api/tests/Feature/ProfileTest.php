<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProfileTest extends TestCase
{
    use RefreshDatabase;

    public function test_profile_endpoints_require_authentication(): void
    {
        $this->getJson('/api/profile')
            ->assertStatus(401)
            ->assertJson(['success' => false, 'message' => 'Silakan login terlebih dahulu']);

        $this->putJson('/api/profile', [])->assertStatus(401);
        $this->putJson('/api/profile/password', [])->assertStatus(401);
    }

    public function test_user_can_view_own_profile(): void
    {
        $user = User::factory()->create([
            'name' => 'Budi Santoso',
            'email' => 'budi@example.com',
            'phone' => '081234567801',
        ]);
        Sanctum::actingAs($user);

        $response = $this->getJson('/api/profile');

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Profil berhasil diambil',
                'data' => [
                    'id' => $user->id,
                    'name' => 'Budi Santoso',
                    'email' => 'budi@example.com',
                    'phone' => '081234567801',
                ],
            ]);
        $this->assertArrayNotHasKey('password', $response->json('data'));
    }

    public function test_user_can_update_own_profile(): void
    {
        $user = User::factory()->create(['email' => 'lama@example.com']);
        Sanctum::actingAs($user);

        $response = $this->putJson('/api/profile', [
            'name' => 'Nama Baru',
            'email' => 'baru@example.com',
            'phone' => '089876543210',
        ]);

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Profil berhasil diperbarui',
                'data' => [
                    'name' => 'Nama Baru',
                    'email' => 'baru@example.com',
                    'phone' => '089876543210',
                ],
            ]);

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'name' => 'Nama Baru',
            'email' => 'baru@example.com',
            'phone' => '089876543210',
        ]);
    }

    public function test_update_profile_allows_keeping_own_email(): void
    {
        $user = User::factory()->create(['email' => 'saya@example.com']);
        Sanctum::actingAs($user);

        $this->putJson('/api/profile', [
            'name' => 'Tetap',
            'email' => 'saya@example.com',
            'phone' => '0812',
        ])->assertOk();
    }

    public function test_update_profile_validates_fields_and_unique_email(): void
    {
        User::factory()->create(['email' => 'sudah@example.com']);
        $user = User::factory()->create(['email' => 'saya@example.com']);
        Sanctum::actingAs($user);

        $response = $this->putJson('/api/profile', [
            'name' => '',
            'email' => 'bukan-email',
            'phone' => str_repeat('1', 21),
        ]);

        $response->assertStatus(422)->assertJsonPath('success', false);
        $errors = $response->json('data');
        $this->assertArrayHasKey('name', $errors);
        $this->assertArrayHasKey('email', $errors);
        $this->assertArrayHasKey('phone', $errors);

        $duplicate = $this->putJson('/api/profile', [
            'name' => 'Nama',
            'email' => 'sudah@example.com',
            'phone' => '0812',
        ]);

        $duplicate->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('email', $duplicate->json('data'));
    }

    public function test_user_can_change_password_with_correct_current_password(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->putJson('/api/profile/password', [
            'current_password' => 'password',
            'password' => 'passwordBaru123',
            'password_confirmation' => 'passwordBaru123',
        ]);

        $response->assertOk()->assertJson([
            'success' => true,
            'message' => 'Password berhasil diganti',
            'data' => null,
        ]);
        $this->assertTrue(Hash::check('passwordBaru123', $user->fresh()->password));
        $this->assertFalse(Hash::check('password', $user->fresh()->password));
    }

    public function test_change_password_rejects_wrong_current_password(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->putJson('/api/profile/password', [
            'current_password' => 'salah',
            'password' => 'passwordBaru123',
            'password_confirmation' => 'passwordBaru123',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Password saat ini salah',
            ]);
        $this->assertArrayHasKey('current_password', $response->json('data'));
        $this->assertTrue(Hash::check('password', $user->fresh()->password));
    }

    public function test_change_password_validates_confirmation_length_and_difference(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $mismatch = $this->putJson('/api/profile/password', [
            'current_password' => 'password',
            'password' => 'passwordBaru123',
            'password_confirmation' => 'berbeda',
        ]);
        $mismatch->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('password', $mismatch->json('data'));

        $tooShort = $this->putJson('/api/profile/password', [
            'current_password' => 'password',
            'password' => 'pendek',
            'password_confirmation' => 'pendek',
        ]);
        $tooShort->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('password', $tooShort->json('data'));

        $same = $this->putJson('/api/profile/password', [
            'current_password' => 'password',
            'password' => 'password',
            'password_confirmation' => 'password',
        ]);
        $same->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('password', $same->json('data'));

        $this->assertTrue(Hash::check('password', $user->fresh()->password));
    }
}
