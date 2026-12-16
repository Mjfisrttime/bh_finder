<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BoardingHouse;
use App\Models\ModelWeight;
use App\Models\ModelWeightTiered;
use App\Models\Room;
use App\Models\SearchLog;
use App\Models\TrainingData;
use App\Models\User;
use App\Services\AI\LinearRegressionModelService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class AdminDashboardController extends Controller
{
    public function index(): JsonResponse
    {
        $totalBh = BoardingHouse::query()->count();
        $totalOwners = User::query()->where('role', 'owner')->count();

        $roomStats = Room::query()
            ->selectRaw("
                COUNT(*) as total_rooms,
                SUM(CASE WHEN status = 'available' THEN 1 ELSE 0 END) as available_rooms,
                SUM(CASE WHEN status = 'occupied' THEN 1 ELSE 0 END) as occupied_rooms
            ")
            ->first();

        $totalRooms = (int) ($roomStats?->total_rooms ?? 0);
        $availableRooms = (int) ($roomStats?->available_rooms ?? 0);
        $occupiedRooms = (int) ($roomStats?->occupied_rooms ?? 0);
        $occupancyRate = $totalRooms > 0 ? round(($occupiedRooms / $totalRooms) * 100.0, 1) : 0.0;

        $totalSearches = SearchLog::query()->count();
        $totalTrainingSamples = TrainingData::query()->count();

        $legacyTrainedCities = ModelWeight::query()
            ->where('training_samples', '>=', LinearRegressionModelService::MIN_SAMPLES_LEGACY)
            ->pluck('city');

        $tieredTrainedCities = ModelWeightTiered::query()
            ->where('training_samples', '>=', LinearRegressionModelService::MIN_SAMPLES_TIER)
            ->where('model_version', LinearRegressionModelService::MODEL_VERSION)
            ->select('city')
            ->distinct()
            ->pluck('city');

        $trainedCities = $legacyTrainedCities
            ->merge($tieredTrainedCities)
            ->map(static fn ($city): string => trim((string) $city))
            ->filter(static fn (string $city): bool => $city !== '')
            ->unique(static fn (string $city): string => mb_strtolower($city))
            ->count();

        return ApiResponse::success([
            'stats' => [
                'total_bh' => $totalBh,
                'total_rooms' => $totalRooms,
                'available_rooms' => $availableRooms,
                'occupied_rooms' => $occupiedRooms,
                'total_owners' => $totalOwners,
                'occupancy_rate' => $occupancyRate,
                'total_searches' => $totalSearches,
                'total_training_samples' => $totalTrainingSamples,
                'trained_cities' => $trainedCities,
            ],
        ], 'Admin dashboard loaded successfully.');
    }
}
