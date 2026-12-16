<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class AdminOwnerController extends Controller
{
    public function index(): JsonResponse
    {
        $owners = User::query()
            ->where('role', 'owner')
            ->withCount([
                'boardingHouses',
                'rooms',
                'rooms as available_rooms_count' => static function ($query): void {
                    $query->where('rooms.status', 'available');
                },
            ])
            ->orderBy('full_name')
            ->get()
            ->map(static fn (User $owner): array => [
                ...ApiResponse::user($owner),
                'boarding_houses_count' => (int) ($owner->boarding_houses_count ?? 0),
                'rooms_count' => (int) ($owner->rooms_count ?? 0),
                'available_rooms_count' => (int) ($owner->available_rooms_count ?? 0),
            ])
            ->values()
            ->all();

        return ApiResponse::success([
            'owners' => $owners,
        ], 'Owners retrieved successfully.');
    }
}
