<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['item_id', 'user_id', 'message', 'status'])]
class Claim extends Model
{
    /**
     * Nilai yang diizinkan untuk kolom enum (dipakai juga di validasi).
     */
    public const STATUSES = ['pending', 'approved', 'rejected'];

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
}
