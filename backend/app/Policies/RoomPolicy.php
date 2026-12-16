<?php

declare(strict_types=1);

namespace App\Policies;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\User;

class RoomPolicy
{
    public function before(User $user, string $ability): ?bool
    {
        if ($user->isAdmin()) {
            return true;
        }

        return null;
    }

    public function view(User $user, Room $room): bool
    {
        $room->loadMissing('boardingHouse');

        return $user->isOwner() && $room->boardingHouse?->owner_id === $user->id;
    }

    public function create(User $user, BoardingHouse $boardingHouse): bool
    {
        return $user->isOwner() && $boardingHouse->owner_id === $user->id;
    }

    public function update(User $user, Room $room): bool
    {
        $room->loadMissing('boardingHouse');

        return $user->isOwner() && $room->boardingHouse?->owner_id === $user->id;
    }

    public function delete(User $user, Room $room): bool
    {
        $room->loadMissing('boardingHouse');

        return $user->isOwner() && $room->boardingHouse?->owner_id === $user->id;
    }
}
