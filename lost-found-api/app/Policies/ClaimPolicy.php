<?php

namespace App\Policies;

use App\Models\Claim;
use App\Models\User;

class ClaimPolicy
{
    /**
     * Hanya pemilik barang yang boleh memproses klaimnya.
     */
    public function updateStatus(User $user, Claim $claim): bool
    {
        return $user->id === $claim->item->user_id;
    }
}
