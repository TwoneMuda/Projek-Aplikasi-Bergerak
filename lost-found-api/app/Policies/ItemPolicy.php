<?php

namespace App\Policies;

use App\Models\Item;
use App\Models\User;

class ItemPolicy
{
    /**
     * Hanya pemilik barang yang boleh mengubah datanya.
     */
    public function update(User $user, Item $item): bool
    {
        return $user->id === $item->user_id;
    }

    /**
     * Hanya pemilik barang yang boleh mengubah statusnya.
     */
    public function updateStatus(User $user, Item $item): bool
    {
        return $this->update($user, $item);
    }

    /**
     * Hanya pemilik barang yang boleh melihat klaim masuk.
     */
    public function viewClaims(User $user, Item $item): bool
    {
        return $this->update($user, $item);
    }

    /**
     * Hanya pemilik barang yang boleh menghapusnya.
     */
    public function delete(User $user, Item $item): bool
    {
        return $this->update($user, $item);
    }
}
