<?php

declare(strict_types=1);

namespace App\Policies;

use App\Models\BoardingHouse;
use App\Models\User;

class BoardingHousePolicy
{
    public function before(User $user, string $ability): ?bool
    {
        if ($user->isAdmin()) {
            return true;
        }

        return null;
    }

    public function viewAny(User $user): bool
    {
        return $user->isOwner();
    }

    public function view(User $user, BoardingHouse $boardingHouse): bool
    {
        return $user->isOwner() && $boardingHouse->owner_id === $user->id;
    }

    public function create(User $user): bool
    {
        return $user->isOwner();
    }

    public function update(User $user, BoardingHouse $boardingHouse): bool
    {
        return $user->isOwner() && $boardingHouse->owner_id === $user->id;
    }

    public function delete(User $user, BoardingHouse $boardingHouse): bool
    {
        return $user->isOwner() && $boardingHouse->owner_id === $user->id;
    }

    public function manageRooms(User $user, BoardingHouse $boardingHouse): bool
    {
        return $user->isOwner() && $boardingHouse->owner_id === $user->id;
    }
}
