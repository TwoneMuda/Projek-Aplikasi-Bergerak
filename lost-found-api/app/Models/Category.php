<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\WithoutTimestamps;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['name'])]
#[WithoutTimestamps] // tabel categories tidak punya created_at & updated_at
class Category extends Model
{
    /**
     * Relasi: satu kategori memiliki banyak barang.
     */
    public function items(): HasMany
    {
        return $this->hasMany(Item::class);
    }
}
