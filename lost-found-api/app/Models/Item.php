<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['user_id', 'category_id', 'type', 'title', 'description', 'location', 'date', 'image', 'status'])]
class Item extends Model
{
    /**
     * Nilai yang diizinkan untuk kolom enum (dipakai juga di validasi).
     */
    public const TYPES = ['lost', 'found'];

    public const STATUSES = ['open', 'claimed', 'returned'];

    protected $attributes = [
        'status' => 'open',
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'date' => 'date', // otomatis menjadi objek Carbon
        ];
    }

    /**
     * Relasi: barang dimiliki oleh satu user.
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Relasi: barang termasuk satu kategori.
     */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    /**
     * Relasi: satu barang memiliki banyak klaim.
     */
    public function claims(): HasMany
    {
        return $this->hasMany(Claim::class);
    }

    /**
     * URL lengkap gambar barang (null jika tidak ada gambar).
     * URL mengikuti host dari request, jadi tetap bisa diakses dari HP/emulator.
     */
    protected function imageUrl(): Attribute
    {
        return Attribute::get(fn () => $this->image ? asset('api/files/'.$this->image) : null);
    }

    /**
     * Scope untuk memfilter daftar barang. Filter yang kosong dilewati.
     *
     * @param  array{type?: ?string, category_id?: ?int, search?: ?string, status?: ?string}  $filters
     */
    public function scopeFilter(Builder $query, array $filters): Builder
    {
        return $query
            ->when($filters['type'] ?? null, fn (Builder $q, string $type) => $q->where('type', $type))
            ->when($filters['category_id'] ?? null, fn (Builder $q, $categoryId) => $q->where('category_id', $categoryId))
            ->when($filters['status'] ?? null, fn (Builder $q, string $status) => $q->where('status', $status))
            ->when($filters['search'] ?? null, function (Builder $q, string $search) {
                // Kata kunci dicari di judul, deskripsi, dan lokasi
                $q->where(function (Builder $q) use ($search) {
                    $q->where('title', 'like', "%{$search}%")
                        ->orWhere('description', 'like', "%{$search}%")
                        ->orWhere('location', 'like', "%{$search}%");
                });
            });
    }
}
