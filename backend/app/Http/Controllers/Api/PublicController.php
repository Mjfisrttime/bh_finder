<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Public\LogRoomClickRequest;
use App\Http\Requests\Public\SearchRoomsRequest;
use App\Models\BoardingHouse;
use App\Models\Room;
use App\Services\AI\AITrainingOrchestratorService;
use App\Services\AI\RecommendationEngineService;
use App\Services\AI\SearchLoggerService;
use App\Services\RoomPhotoService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;

class PublicController extends Controller
{
    /** @var list<string> */
    private const FALLBACK_CITIES = ['San Miguel', 'Tandag City', 'Other'];

    private const SEARCH_LOG_DEDUP_TTL_SECONDS = 60;

    private const CLICK_DEDUP_TTL_SECONDS = 300;

    public function __construct(
        private readonly RecommendationEngineService $recommendationEngine,
        private readonly SearchLoggerService $searchLogger,
        private readonly AITrainingOrchestratorService $orchestrator,
        private readonly RoomPhotoService $photoService,
    ) {}

    public function roomPhoto(string $filename): StreamedResponse|JsonResponse
    {
        if (! $this->photoService->isSafeFilename($filename)) {
            return ApiResponse::error('Room photo not found.', 404);
        }

        $path = 'rooms/'.$filename;

        if (! Storage::disk('public')->exists($path)) {
            return ApiResponse::error('Room photo not found.', 404);
        }

        return Storage::disk('public')->response($path, null, [
            'Cache-Control' => 'public, max-age=86400',
        ]);
    }

    public function cities(): JsonResponse
    {
        $bhCounts = BoardingHouse::query()
            ->selectRaw('city, COUNT(*) as boarding_house_count')
            ->whereNotNull('city')
            ->where('city', '!=', '')
            ->groupBy('city')
            ->orderBy('city')
            ->get();

        if ($bhCounts->isEmpty()) {
            $fallbackStats = array_map(
                static fn (string $city): array => [
                    'city' => $city,
                    'boarding_house_count' => 0,
                    'available_room_count' => 0,
                ],
                self::FALLBACK_CITIES,
            );

            return ApiResponse::success([
                'cities' => self::FALLBACK_CITIES,
                'city_stats' => $fallbackStats,
            ], 'Cities retrieved successfully.');
        }

        $availableRows = Room::query()
            ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->selectRaw('boarding_houses.city as city, COUNT(*) as available_room_count')
            ->where('rooms.status', 'available')
            ->groupBy('boarding_houses.city')
            ->get();

        /** @var array<string, int> $availableCounts */
        $availableCounts = [];
        foreach ($availableRows as $row) {
            $key = mb_strtolower(trim((string) $row->city));
            if ($key !== '') {
                $availableCounts[$key] = ($availableCounts[$key] ?? 0) + (int) $row->available_room_count;
            }
        }

        /** @var array<string, array{city: string, boarding_house_count: int}> $mergedCities */
        $mergedCities = [];
        foreach ($bhCounts as $row) {
            $cityName = trim((string) $row->city);
            if ($cityName === '') {
                continue;
            }

            $key = mb_strtolower($cityName);
            if (! isset($mergedCities[$key])) {
                $mergedCities[$key] = [
                    'city' => $cityName,
                    'boarding_house_count' => 0,
                ];
            }

            $mergedCities[$key]['boarding_house_count'] += (int) $row->boarding_house_count;
        }

        uasort($mergedCities, static fn (array $a, array $b): int => strcasecmp($a['city'], $b['city']));

        $cities = [];
        $cityStats = [];

        foreach ($mergedCities as $key => $entry) {
            $cities[] = $entry['city'];
            $cityStats[] = [
                'city' => $entry['city'],
                'boarding_house_count' => $entry['boarding_house_count'],
                'available_room_count' => $availableCounts[$key] ?? 0,
            ];
        }

        return ApiResponse::success([
            'cities' => $cities,
            'city_stats' => $cityStats,
        ], 'Cities retrieved successfully.');
    }

    public function search(SearchRoomsRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $city = trim((string) $validated['city']);
        $maxBudget = isset($validated['max_budget']) ? (int) $validated['max_budget'] : 5000;
        $wifi = filter_var($validated['wifi'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $ac = filter_var($validated['ac'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $bathroom = filter_var($validated['bathroom'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $kitchen = filter_var($validated['kitchen'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $parking = filter_var($validated['parking'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $cityOnly = filter_var($validated['city_only'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $page = isset($validated['page']) ? max(1, (int) $validated['page']) : 1;
        $perPage = isset($validated['per_page']) ? max(1, min(50, (int) $validated['per_page'])) : 10;

        $preferences = [
            'city' => $city,
            'max_budget' => $maxBudget,
            'wifi' => $wifi,
            'ac' => $ac,
            'bathroom' => $bathroom,
            'kitchen' => $kitchen,
            'parking' => $parking,
        ];

        $allRooms = $this->recommendationEngine->getRecommendations($preferences, 500, $cityOnly);
        $total = $allRooms->count();
        $lastPage = max(1, (int) ceil($total / $perPage));

        if ($page === 1) {
            $userId = $request->user('sanctum')?->id;
            $dedupHash = sha1(implode('|', [
                (string) ($request->ip() ?? 'unknown'),
                mb_strtolower($city),
                (string) $maxBudget,
                $wifi ? '1' : '0',
                $ac ? '1' : '0',
                $bathroom ? '1' : '0',
                $kitchen ? '1' : '0',
                $parking ? '1' : '0',
            ]));

            try {
                if (Cache::add('search_log_dedup:'.$dedupHash, true, self::SEARCH_LOG_DEDUP_TTL_SECONDS)) {
                    $this->searchLogger->logSearch($preferences, $total, $userId);
                }
            } catch (Throwable $e) {
                report($e);
            }

            try {
                $this->orchestrator->autoTrainIfNeeded($city);
            } catch (Throwable $e) {
                report($e);
            }
        }

        $pagedRooms = $allRooms
            ->slice(($page - 1) * $perPage, $perPage)
            ->map(static fn (Room $room): array => ApiResponse::roomSearch($room))
            ->values()
            ->all();

        $mapMarkers = $allRooms
            ->filter(static fn (Room $room): bool => $room->boardingHouse?->latitude !== null
                && $room->boardingHouse?->longitude !== null
                && ! ((float) $room->boardingHouse->latitude === 0.0 && (float) $room->boardingHouse->longitude === 0.0))
            ->map(static fn (Room $room): array => ApiResponse::roomSearch($room))
            ->values()
            ->all();

        return ApiResponse::success([
            'rooms' => $pagedRooms,
            'map_markers' => $mapMarkers,
            'applied_filters' => [
                'city' => $city,
                'max_budget' => $maxBudget,
                'wifi' => $wifi,
                'ac' => $ac,
                'bathroom' => $bathroom,
                'kitchen' => $kitchen,
                'parking' => $parking,
                'page' => $page,
                'per_page' => $perPage,
                'city_only' => $cityOnly,
            ],
            'meta' => [
                'current_page' => $page,
                'per_page' => $perPage,
                'total' => $total,
                'last_page' => $lastPage,
            ],
        ], 'Room search completed.');
    }

    public function logClick(LogRoomClickRequest $request, Room $room): JsonResponse
    {
        if ($room->status !== 'available') {
            return ApiResponse::error('Cannot log click for an occupied room.', 422);
        }

        $room->loadMissing(['boardingHouse', 'tierClassification']);
        $city = trim((string) ($room->boardingHouse?->city ?? ''));
        $tier = $room->tierClassification?->assigned_tier;

        $clickDedupKey = 'room_click_dedup:'.sha1(((string) ($request->ip() ?? 'unknown')).'|'.$room->id);
        if (! Cache::add($clickDedupKey, true, self::CLICK_DEDUP_TTL_SECONDS)) {
            return ApiResponse::success([
                'logged' => false,
                'duplicate' => true,
                'training_triggered' => false,
                'city' => $city,
                'tier' => $tier,
            ], 'Duplicate room click ignored.');
        }

        $validated = $request->validated();

        $preferences = [
            'budget' => isset($validated['budget']) ? (int) $validated['budget'] : 5000,
            'wifi' => filter_var($validated['wifi'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'ac' => filter_var($validated['ac'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'bathroom' => filter_var($validated['bathroom'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'kitchen' => filter_var($validated['kitchen'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'parking' => filter_var($validated['parking'] ?? false, FILTER_VALIDATE_BOOLEAN),
        ];

        $result = $this->searchLogger->logClickTrainingData($room, $preferences);

        if (! $result['logged']) {
            Cache::forget($clickDedupKey);
        }

        return ApiResponse::success($result, $result['logged']
            ? 'Room click logged successfully.'
            : ($result['message'] ?? 'Room click was not logged.'));
    }
}
