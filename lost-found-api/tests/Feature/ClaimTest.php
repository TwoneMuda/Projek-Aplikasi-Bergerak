<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Claim;
use App\Models\Item;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ClaimTest extends TestCase
{
    use RefreshDatabase;

    private function createItem(User $owner, array $overrides = []): Item
    {
        $category = Category::firstOrCreate(['name' => 'Elektronik']);

        return Item::create(array_merge([
            'user_id' => $owner->id,
            'category_id' => $category->id,
            'type' => 'found',
            'title' => 'HP ditemukan di kantin',
            'description' => 'HP warna putih dengan casing bening.',
            'location' => 'Kantin Fakultas Teknik',
            'date' => now()->toDateString(),
            'status' => 'open',
        ], $overrides));
    }

    private function createClaim(Item $item, User $user, string $status = 'pending', string $message = 'Ini milik saya.'): Claim
    {
        return Claim::create([
            'item_id' => $item->id,
            'user_id' => $user->id,
            'message' => $message,
            'status' => $status,
        ]);
    }

    public function test_claim_endpoints_require_authentication(): void
    {
        $owner = User::factory()->create();
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, User::factory()->create());

        $this->getJson('/api/claims')->assertStatus(401);
        $this->getJson("/api/items/{$item->id}/claims")->assertStatus(401);
        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim'])->assertStatus(401);
        $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'approved'])->assertStatus(401);
    }

    public function test_my_claims_returns_only_authenticated_users_claims_latest_first(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $other = User::factory()->create();
        $item = $this->createItem($owner, ['title' => 'HP ditemukan']);

        $older = $this->createClaim($item, $claimant, 'rejected', 'Klaim lama');
        $older->forceFill(['created_at' => now()->subDay()])->save();
        $newer = $this->createClaim($item, $claimant, 'pending', 'Klaim baru');
        $this->createClaim($item, $other, 'pending', 'Klaim orang lain');

        Sanctum::actingAs($claimant);

        $response = $this->getJson('/api/claims');

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Data klaim saya berhasil diambil',
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $newer->id)
            ->assertJsonPath('data.1.id', $older->id)
            ->assertJsonPath('data.0.user.id', $claimant->id)
            ->assertJsonPath('data.0.item.id', $item->id)
            ->assertJsonPath('data.0.item.title', 'HP ditemukan')
            ->assertJsonPath('data.0.item.category.name', 'Elektronik');
    }

    public function test_item_owner_can_view_claims_for_item(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create(['name' => 'Budi Santoso']);
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, $claimant, 'pending', 'Ciri-cirinya ada stiker.');

        Sanctum::actingAs($owner);

        $this->getJson("/api/items/{$item->id}/claims")
            ->assertOk()
            ->assertJsonPath('message', 'Data klaim barang berhasil diambil')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $claim->id)
            ->assertJsonPath('data.0.user.name', 'Budi Santoso');
    }

    public function test_non_owner_cannot_view_claims_for_item(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $item = $this->createItem($owner);
        $this->createClaim($item, $other);

        Sanctum::actingAs($other);

        $this->getJson("/api/items/{$item->id}/claims")
            ->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Anda tidak memiliki akses untuk aksi ini',
            ]);
    }

    public function test_user_can_submit_claim_with_evidence(): void
    {
        Storage::fake('public');
        $owner = User::factory()->create();
        $claimant = User::factory()->create(['name' => 'Siti Rahayu']);
        $item = $this->createItem($owner);
        Sanctum::actingAs($claimant);

        $response = $this->post("/api/items/{$item->id}/claims", [
            'message' => '  HP ini milik saya, ada goresan di sudut kanan.  ',
            'evidence' => UploadedFile::fake()->image('bukti.jpg', 120, 120),
        ], ['Accept' => 'application/json']);

        $response->assertStatus(201)
            ->assertJson([
                'success' => true,
                'message' => 'Klaim berhasil dikirim',
                'data' => [
                    'item_id' => $item->id,
                    'user_id' => $claimant->id,
                    'message' => 'HP ini milik saya, ada goresan di sudut kanan.',
                    'status' => 'pending',
                ],
            ])
            ->assertJsonPath('data.user.name', 'Siti Rahayu')
            ->assertJsonPath('data.item.id', $item->id);

        $claim = Claim::firstOrFail();
        $this->assertNotNull($claim->evidence);
        $this->assertNotNull($response->json('data.evidence_url'));
        Storage::disk('public')->assertExists($claim->evidence);
    }

    public function test_user_can_submit_claim_without_evidence(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        Sanctum::actingAs($claimant);

        $this->postJson("/api/items/{$item->id}/claims", [
            'message' => 'Itu barang saya.',
        ])->assertStatus(201)
            ->assertJsonPath('data.evidence_url', null);

        $this->assertDatabaseHas('claims', [
            'item_id' => $item->id,
            'user_id' => $claimant->id,
            'message' => 'Itu barang saya.',
            'status' => 'pending',
            'evidence' => null,
        ]);
    }

    public function test_submit_claim_validates_message_and_evidence(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        Sanctum::actingAs($claimant);

        $missing = $this->postJson("/api/items/{$item->id}/claims", []);
        $missing->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('message', $missing->json('data'));

        $tooLong = $this->postJson("/api/items/{$item->id}/claims", [
            'message' => str_repeat('a', 1001),
        ]);
        $tooLong->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('message', $tooLong->json('data'));

        $badEvidence = $this->post("/api/items/{$item->id}/claims", [
            'message' => 'Klaim',
            'evidence' => UploadedFile::fake()->create('bukti.pdf', 100, 'application/pdf'),
        ], ['Accept' => 'application/json']);
        $badEvidence->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('evidence', $badEvidence->json('data'));
    }

    public function test_cannot_submit_claim_for_lost_item(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner, ['type' => 'lost']);
        Sanctum::actingAs($claimant);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Klaim hanya untuk barang temuan',
            ]);
    }

    public function test_cannot_submit_claim_for_own_item(): void
    {
        $owner = User::factory()->create();
        $item = $this->createItem($owner);
        Sanctum::actingAs($owner);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim'])
            ->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Kamu tidak bisa mengklaim barang milikmu sendiri',
            ]);
    }

    public function test_cannot_submit_claim_for_non_open_item(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner, ['status' => 'claimed']);
        Sanctum::actingAs($claimant);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Barang sudah tidak bisa diklaim',
            ]);
    }

    public function test_cannot_submit_duplicate_active_claim_but_can_after_rejected(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        $existing = $this->createClaim($item, $claimant, 'pending');
        Sanctum::actingAs($claimant);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim lagi'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Kamu sudah mengajukan klaim untuk barang ini',
            ]);

        $existing->update(['status' => 'rejected']);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim ulang'])
            ->assertStatus(201);

        $this->assertDatabaseHas('claims', [
            'item_id' => $item->id,
            'user_id' => $claimant->id,
            'status' => 'pending',
            'message' => 'Klaim ulang',
        ]);
    }

    public function test_approved_claim_also_blocks_duplicate_claim(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        $this->createClaim($item, $claimant, 'approved');
        Sanctum::actingAs($claimant);

        $this->postJson("/api/items/{$item->id}/claims", ['message' => 'Klaim lagi'])
            ->assertStatus(422)
            ->assertJson(['message' => 'Kamu sudah mengajukan klaim untuk barang ini']);
    }

    public function test_owner_can_approve_claim_and_other_pending_claims_are_rejected(): void
    {
        $owner = User::factory()->create();
        $first = User::factory()->create();
        $second = User::factory()->create();
        $third = User::factory()->create();
        $item = $this->createItem($owner);
        $approved = $this->createClaim($item, $first, 'pending', 'Klaim pertama');
        $otherPending = $this->createClaim($item, $second, 'pending', 'Klaim kedua');
        $otherRejected = $this->createClaim($item, $third, 'rejected', 'Sudah ditolak');
        Sanctum::actingAs($owner);

        $response = $this->patchJson("/api/claims/{$approved->id}/status", [
            'status' => 'approved',
        ]);

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Klaim berhasil disetujui',
                'data' => [
                    'id' => $approved->id,
                    'status' => 'approved',
                ],
            ])
            ->assertJsonPath('data.item.status', 'claimed');

        $this->assertSame('approved', $approved->fresh()->status);
        $this->assertSame('rejected', $otherPending->fresh()->status);
        $this->assertSame('rejected', $otherRejected->fresh()->status);
        $this->assertSame('claimed', $item->fresh()->status);
        $this->assertNotNull($otherPending->fresh()->updated_at);
    }

    public function test_owner_can_reject_claim_and_item_remains_open(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $other = User::factory()->create();
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, $claimant, 'pending');
        $otherClaim = $this->createClaim($item, $other, 'pending');
        Sanctum::actingAs($owner);

        $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'rejected'])
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Klaim berhasil ditolak',
                'data' => [
                    'id' => $claim->id,
                    'status' => 'rejected',
                ],
            ])
            ->assertJsonPath('data.item.status', 'open');

        $this->assertSame('rejected', $claim->fresh()->status);
        $this->assertSame('pending', $otherClaim->fresh()->status);
        $this->assertSame('open', $item->fresh()->status);
    }

    public function test_non_owner_cannot_update_claim_status(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, $claimant);
        Sanctum::actingAs($claimant);

        $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'approved'])
            ->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Anda tidak memiliki akses untuk aksi ini',
            ]);

        $this->assertSame('pending', $claim->fresh()->status);
    }

    public function test_processed_claim_cannot_be_updated_again(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        $rejected = $this->createClaim($item, $claimant, 'rejected');
        $approved = $this->createClaim($item, User::factory()->create(), 'approved');
        Sanctum::actingAs($owner);

        $this->patchJson("/api/claims/{$rejected->id}/status", ['status' => 'approved'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Klaim sudah diproses',
            ]);

        $this->patchJson("/api/claims/{$approved->id}/status", ['status' => 'rejected'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Klaim sudah diproses',
            ]);

        $this->assertSame('rejected', $rejected->fresh()->status);
        $this->assertSame('approved', $approved->fresh()->status);
    }

    public function test_cannot_approve_claim_when_item_is_not_open(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner, ['status' => 'returned']);
        $claim = $this->createClaim($item, $claimant, 'pending');
        Sanctum::actingAs($owner);

        $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'approved'])
            ->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Barang sudah tidak bisa diklaim',
            ]);

        $this->assertSame('pending', $claim->fresh()->status);
        $this->assertSame('returned', $item->fresh()->status);
    }

    public function test_update_claim_status_validates_status_value(): void
    {
        $owner = User::factory()->create();
        $claimant = User::factory()->create();
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, $claimant, 'pending');
        Sanctum::actingAs($owner);

        $pending = $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'pending']);
        $pending->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('status', $pending->json('data'));

        $invalid = $this->patchJson("/api/claims/{$claim->id}/status", ['status' => 'diproses']);
        $invalid->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('status', $invalid->json('data'));

        $missing = $this->patchJson("/api/claims/{$claim->id}/status", []);
        $missing->assertStatus(422)->assertJsonPath('success', false);
        $this->assertArrayHasKey('status', $missing->json('data'));
    }

    public function test_deleting_item_removes_claim_evidence_file(): void
    {
        Storage::fake('public');
        $owner = User::factory()->create();
        $item = $this->createItem($owner);
        $claim = $this->createClaim($item, User::factory()->create());
        $path = UploadedFile::fake()->image('bukti.jpg')->store('claims', 'public');
        $claim->update(['evidence' => $path]);
        Storage::disk('public')->assertExists($path);
        Sanctum::actingAs($owner);

        $this->deleteJson("/api/items/{$item->id}")->assertOk();

        Storage::disk('public')->assertMissing($path);
        $this->assertDatabaseMissing('claims', ['id' => $claim->id]);
    }
}
