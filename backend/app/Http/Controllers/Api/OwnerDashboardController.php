<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OwnerDashboardController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $totalBh = $user->boardingHouses()->count();

        $roomStats = Room::query()
            ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->where('boarding_houses.owner_id', $user->id)
            ->selectRaw("
                COUNT(*) as total_rooms,
                SUM(CASE WHEN rooms.status = 'available' THEN 1 ELSE 0 END) as available_rooms,
                SUM(CASE WHEN rooms.status = 'occupied' THEN 1 ELSE 0 END) as occupied_rooms,
                AVG(rooms.price) as avg_price
            ")
            ->first();

        $totalRooms = (int) ($roomStats?->total_rooms ?? 0);
        $availableRooms = (int) ($roomStats?->available_rooms ?? 0);
        $occupiedRooms = (int) ($roomStats?->occupied_rooms ?? 0);
        $avgPrice = $roomStats?->avg_price !== null ? round((float) $roomStats->avg_price, 2) : 0.0;
        $occupancyRate = $totalRooms > 0 ? round(($occupiedRooms / $totalRooms) * 100.0, 1) : 0.0;

        $recentBoardingHouses = $user->boardingHouses()
            ->withCount(['rooms', 'availableRooms'])
            ->orderByDesc('id')
            ->limit(5)
            ->get()
            ->map(static fn (BoardingHouse $bh): array => ApiResponse::boardingHouse($bh))
            ->values()
            ->all();

        return ApiResponse::success([
            'stats' => [
                'total_bh' => $totalBh,
                'total_rooms' => $totalRooms,
                'available_rooms' => $availableRooms,
                'occupied_rooms' => $occupiedRooms,
                'avg_price' => $avgPrice,
                'occupancy_rate' => $occupancyRate,
            ],
            'user' => ApiResponse::user($user),
            'recent_boarding_houses' => $recentBoardingHouses,
        ], 'Owner dashboard loaded successfully.');
    }
}
