<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['item_id', 'user_id', 'message', 'evidence', 'status'])]
class Claim extends Model
{
    /**
     * Nilai yang diizinkan untuk kolom enum (dipakai juga di validasi).
     */
    public const STATUSES = ['pending', 'approved', 'rejected'];

    /**
     * Status yang bisa dipilih pemilik barang saat memproses klaim.
     */
    public const DECISION_STATUSES = ['approved', 'rejected'];

    /**
     * Relasi: klaim ditujukan untuk satu barang.
     */
    public function item(): BelongsTo
    {
        return $this->belongsTo(Item::class);
    }

    /**
     * Relasi: klaim dibuat oleh satu user.
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * URL lengkap foto bukti klaim (null jika tidak ada bukti).
     */
    protected function evidenceUrl(): Attribute
    {
        return Attribute::get(fn () => $this->evidence ? asset('api/files/'.$this->evidence) : null);
    }
}
