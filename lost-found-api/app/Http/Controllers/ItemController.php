<?php

namespace App\Http\Controllers;

use App\Http\Requests\ItemIndexRequest;
use App\Http\Requests\StoreItemRequest;
use App\Http\Requests\UpdateItemRequest;
use App\Http\Requests\UpdateItemStatusRequest;
use App\Http\Resources\ItemResource;
use App\Models\Item;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;

class ItemController extends Controller
{
    /**
     * Jumlah barang per halaman.
     */
    private const PER_PAGE = 10;

    /**
     * GET /api/items — daftar barang (publik) dengan filter & pagination.
     */
    public function index(ItemIndexRequest $request): JsonResponse
    {
        $items = Item::with(['user', 'category']) // eager loading menghindari N+1 query
            ->filter($request->validated())
            ->latest()
            ->paginate(self::PER_PAGE);

        return ApiResponse::success(ItemResource::collection($items), 'Data barang berhasil diambil');
    }

    /**
     * GET /api/items/{item} — detail barang (publik).
     */
    public function show(Item $item): JsonResponse
    {
        $item->load(['user', 'category']);

        return ApiResponse::success(new ItemResource($item), 'Detail barang berhasil diambil');
    }

    /**
     * POST /api/items — tambah barang (wajib login, mendukung upload gambar).
     */
    public function store(StoreItemRequest $request): JsonResponse
    {
        $data = $request->safe()->except('image');

        // Gambar disimpan ke storage/app/public/items, di database hanya disimpan path-nya
        if ($request->hasFile('image')) {
            $data['image'] = $request->file('image')->store('items', 'public');
        }

        // Relasi items() otomatis mengisi user_id dengan user yang sedang login
        $item = $request->user()->items()->create($data);

        return ApiResponse::success(new ItemResource($item->load(['user', 'category'])), 'Barang berhasil ditambahkan', 201);
    }

    /**
     * PUT /api/items/{item} — ubah barang (hanya pemilik).
     */
    public function update(UpdateItemRequest $request, Item $item): JsonResponse
    {
        Gate::authorize('update', $item);

        $data = $request->safe()->except('image');

        if ($request->hasFile('image')) {
            $this->deleteImage($item); // gambar lama diganti dengan yang baru
            $data['image'] = $request->file('image')->store('items', 'public');
        }

        $item->update($data);

        return ApiResponse::success(new ItemResource($item->load(['user', 'category'])), 'Barang berhasil diperbarui');
    }

    /**
     * PATCH /api/items/{item}/status — ubah status barang (hanya pemilik).
     */
    public function updateStatus(UpdateItemStatusRequest $request, Item $item): JsonResponse
    {
        Gate::authorize('updateStatus', $item);

        $item->update(['status' => $request->status]);

        return ApiResponse::success(new ItemResource($item->load(['user', 'category'])), 'Status barang berhasil diperbarui');
    }

    /**
     * DELETE /api/items/{item} — hapus barang (hanya pemilik).
     */
    public function destroy(Item $item): JsonResponse
    {
        Gate::authorize('delete', $item);

        $this->deleteImage($item);
        ClaimController::deleteEvidenceFiles($item);
        $item->delete(); // klaim terkait ikut terhapus karena foreign key cascade

        return ApiResponse::success(null, 'Barang berhasil dihapus');
    }

    /**
     * GET /api/my-items — daftar barang milik user yang sedang login (pagination).
     */
    public function myItems(ItemIndexRequest $request): JsonResponse
    {
        $items = $request->user()
            ->items()
            ->with(['user', 'category'])
            ->filter($request->validated())
            ->latest()
            ->paginate(self::PER_PAGE);

        return ApiResponse::success(ItemResource::collection($items), 'Data barang saya berhasil diambil');
    }

    /**
     * Hapus file gambar barang dari storage.
     */
    private function deleteImage(Item $item): void
    {
        if ($item->image) {
            Storage::disk('public')->delete($item->image);
        }
    }
}
