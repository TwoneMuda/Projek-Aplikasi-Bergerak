<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreClaimRequest;
use App\Http\Requests\UpdateClaimStatusRequest;
use App\Http\Resources\ClaimResource;
use App\Models\Claim;
use App\Models\Item;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;

class ClaimController extends Controller
{
    /**
     * GET /api/claims — klaim yang diajukan user yang sedang login.
     */
    public function myClaims(Request $request): JsonResponse
    {
        $claims = $request->user()
            ->claims()
            ->with(['user', 'item.user', 'item.category'])
            ->latest()
            ->get();

        return ApiResponse::success(ClaimResource::collection($claims), 'Data klaim saya berhasil diambil');
    }

    /**
     * GET /api/items/{item}/claims — klaim masuk untuk barang milik user (hanya pemilik).
     */
    public function index(Item $item): JsonResponse
    {
        Gate::authorize('viewClaims', $item);

        $claims = $item->claims()
            ->with('user')
            ->latest()
            ->get();

        return ApiResponse::success(ClaimResource::collection($claims), 'Data klaim barang berhasil diambil');
    }

    /**
     * POST /api/items/{item}/claims — ajukan klaim untuk barang temuan.
     */
    public function store(StoreClaimRequest $request, Item $item): JsonResponse
    {
        $user = $request->user();

        if ($item->type !== 'found') {
            return ApiResponse::error('Klaim hanya untuk barang temuan', 422);
        }

        if ($item->user_id === $user->id) {
            return ApiResponse::error('Kamu tidak bisa mengklaim barang milikmu sendiri', 403);
        }

        if ($item->status !== 'open') {
            return ApiResponse::error('Barang sudah tidak bisa diklaim', 422);
        }

        $alreadyClaimed = $item->claims()
            ->where('user_id', $user->id)
            ->whereIn('status', ['pending', 'approved'])
            ->exists();

        if ($alreadyClaimed) {
            return ApiResponse::error('Kamu sudah mengajukan klaim untuk barang ini', 422);
        }

        $data = [
            'user_id' => $user->id,
            'message' => trim($request->validated('message')),
            'status' => 'pending',
        ];

        if ($request->hasFile('evidence')) {
            $data['evidence'] = $request->file('evidence')->store('claims', 'public');
        }

        $claim = $item->claims()->create($data);

        return ApiResponse::success(
            new ClaimResource($claim->load(['user', 'item.user', 'item.category'])),
            'Klaim berhasil dikirim',
            201,
        );
    }

    /**
     * PATCH /api/claims/{claim}/status — setujui atau tolak klaim (hanya pemilik barang).
     */
    public function updateStatus(UpdateClaimStatusRequest $request, Claim $claim): JsonResponse
    {
        Gate::authorize('updateStatus', $claim);

        $claim->load('item');
        $status = $request->validated('status');

        if ($claim->status !== 'pending') {
            return ApiResponse::error('Klaim sudah diproses', 422);
        }

        if ($status === 'approved' && $claim->item->status !== 'open') {
            return ApiResponse::error('Barang sudah tidak bisa diklaim', 422);
        }

        DB::transaction(function () use ($claim, $status) {
            if ($status === 'approved') {
                // Klaim lain yang masih menunggu otomatis ditolak
                $claim->item->claims()
                    ->where('id', '!=', $claim->id)
                    ->where('status', 'pending')
                    ->update(['status' => 'rejected', 'updated_at' => now()]);

                $claim->update(['status' => 'approved']);
                $claim->item->update(['status' => 'claimed']);
            } else {
                $claim->update(['status' => 'rejected']);
            }
        });

        $message = $status === 'approved' ? 'Klaim berhasil disetujui' : 'Klaim berhasil ditolak';

        return ApiResponse::success(
            new ClaimResource($claim->refresh()->load(['user', 'item.user', 'item.category'])),
            $message,
        );
    }

    /**
     * Hapus file bukti klaim dari storage (dipakai sebelum barang dihapus).
     */
    public static function deleteEvidenceFiles(Item $item): void
    {
        $item->claims()
            ->whereNotNull('evidence')
            ->pluck('evidence')
            ->each(fn (string $path) => Storage::disk('public')->delete($path));
    }
}
