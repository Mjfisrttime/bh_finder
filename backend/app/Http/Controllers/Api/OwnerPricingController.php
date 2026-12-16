<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Owner\PricePreviewRequest;
use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\User;
use App\Services\AI\AnalyticsEngineService;
use App\Services\AI\HybridPricingEngineService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OwnerPricingController extends Controller
{
    public function __construct(
        private readonly HybridPricingEngineService $pricingEngine,
        private readonly AnalyticsEngineService $analytics,
    ) {}

    public function preview(PricePreviewRequest $request): JsonResponse
    {
        $validated = $request->validated();

        /** @var BoardingHouse $boardingHouse */
        $boardingHouse = BoardingHouse::query()->findOrFail((int) $validated['bh_id']);
        $this->authorize('view', $boardingHouse);

        $amenities = [
            'has_wifi' => filter_var($validated['has_wifi'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'has_ac' => filter_var($validated['has_ac'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'has_bathroom' => filter_var($validated['has_bathroom'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'has_kitchen' => filter_var($validated['has_kitchen'] ?? false, FILTER_VALIDATE_BOOLEAN),
            'has_parking' => filter_var($validated['has_parking'] ?? false, FILTER_VALIDATE_BOOLEAN),
        ];

        $capacity = isset($validated['capacity']) ? (int) $validated['capacity'] : 1;
        $preview = $this->pricingEngine->predictPreview($boardingHouse, $amenities, $capacity);

        return ApiResponse::success($preview, 'AI price preview generated successfully.');
    }

    public function insights(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $boardingHouses = $user->boardingHouses()
            ->with([
                'rooms' => static fn ($q) => $q->with('tierClassification')->orderBy('room_number'),
            ])
            ->orderBy('name')
            ->get();

        $bhGroups = [];
        /** @var array<string, string> $cityMap */
        $cityMap = [];

        foreach ($boardingHouses as $bh) {
            $city = trim((string) $bh->city);
            if ($city !== '') {
                $cityKey = mb_strtolower($city);
                $cityMap[$cityKey] ??= $city;
            }

            $roomInsights = [];
            foreach ($bh->rooms as $room) {
                $room->setRelation('boardingHouse', $bh);
                $prediction = $this->pricingEngine->predictForRoom($room);

                $currentPrice = (float) $room->price;
                $recommendedPrice = (float) $prediction['recommended_price'];
                $priceDiff = round($currentPrice - $recommendedPrice, 2);
                $priceDiffPercent = $recommendedPrice > 0.0
                    ? round(($priceDiff / $recommendedPrice) * 100.0, 1)
                    : 0.0;

                $roomInsights[] = [
                    'id' => (int) $room->id,
                    'bh_id' => (int) $bh->id,
                    'bh_name' => (string) $bh->name,
                    'room_number' => (string) $room->room_number,
                    'price' => $currentPrice,
                    'current_price' => $currentPrice,
                    'recommended_price' => (int) $prediction['recommended_price'],
                    'min_price' => (int) $prediction['min_price'],
                    'max_price' => (int) $prediction['max_price'],
                    'price_diff' => $priceDiff,
                    'price_diff_percent' => $priceDiffPercent,
                    'price_status' => (string) $prediction['price_status'],
                    'adjustment' => $prediction['adjustment'],
                    'tier' => (string) $prediction['tier'],
                    'tier_label' => (string) $prediction['tier_label'],
                    'quality_score' => (float) $prediction['quality_score'],
                    'amenity_count' => (int) $prediction['amenity_count'],
                    'confidence' => (int) $prediction['confidence'],
                    'mode' => (string) $prediction['method'],
                    'method' => (string) $prediction['method'],
                    'samples' => (int) $prediction['data_points'],
                    'data_points' => (int) $prediction['data_points'],
                    'capacity' => (int) $room->capacity,
                    'status' => (string) $room->status,
                    'has_wifi' => (bool) $room->has_wifi,
                    'has_ac' => (bool) $room->has_ac,
                    'has_bathroom' => (bool) $room->has_bathroom,
                    'has_kitchen' => (bool) $room->has_kitchen,
                    'has_parking' => (bool) $room->has_parking,
                    'photo_url' => $room->photo_url,
                ];
            }

            $bhGroups[] = [
                'id' => (int) $bh->id,
                'name' => (string) $bh->name,
                'city' => (string) $bh->city,
                'address' => (string) $bh->address,
                'rooms' => $roomInsights,
            ];
        }

        $cities = array_values($cityMap);
        usort($cities, static fn (string $a, string $b): int => strcasecmp($a, $b));

        $cityRoomStats = [];
        if ($cityMap !== []) {
            $cityKeys = array_keys($cityMap);
            $rows = Room::query()
                ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
                ->selectRaw("
                    LOWER(TRIM(boarding_houses.city)) as city_key,
                    COUNT(*) as total_rooms,
                    SUM(CASE WHEN rooms.status = 'available' THEN 1 ELSE 0 END) as available_rooms,
                    AVG(rooms.price) as avg_room_price
                ")
                ->whereIn(DB::raw('LOWER(TRIM(boarding_houses.city))'), $cityKeys)
                ->groupByRaw('LOWER(TRIM(boarding_houses.city))')
                ->get();

            foreach ($rows as $row) {
                $cityRoomStats[(string) $row->city_key] = [
                    'total_rooms' => (int) $row->total_rooms,
                    'available_rooms' => (int) $row->available_rooms,
                    'avg_room_price' => $row->avg_room_price !== null ? round((float) $row->avg_room_price, 2) : 0.0,
                ];
            }
        }

        $citiesAnalysis = [];
        $modelStatus = [];

        foreach ($cities as $city) {
            $rawAnalysis = $this->analytics->getMarketAnalysis($city);
            $roomStats = $cityRoomStats[mb_strtolower($city)] ?? [
                'total_rooms' => 0,
                'available_rooms' => 0,
                'avg_room_price' => 0.0,
            ];

            $amenityMeta = [
                'wifi' => ['name' => 'WiFi', 'count_key' => 'wifi_count', 'pct_key' => 'wifi_pct'],
                'ac' => ['name' => 'Aircon', 'count_key' => 'ac_count', 'pct_key' => 'ac_pct'],
                'bathroom' => ['name' => 'Private Bath', 'count_key' => 'bathroom_count', 'pct_key' => 'bathroom_pct'],
                'kitchen' => ['name' => 'Kitchen', 'count_key' => 'kitchen_count', 'pct_key' => 'kitchen_pct'],
                'parking' => ['name' => 'Parking', 'count_key' => 'parking_count', 'pct_key' => 'parking_pct'],
            ];

            $amenityDemand = [];
            foreach ($amenityMeta as $key => $meta) {
                $pct = (int) ($rawAnalysis['amenities'][$meta['pct_key']] ?? 0);
                $amenityDemand[] = [
                    'key' => $key,
                    'name' => $meta['name'],
                    'count' => (int) ($rawAnalysis['amenities'][$meta['count_key']] ?? 0),
                    'percentage' => $pct,
                ];
            }

            $totalBucketSearches = array_sum(array_map(
                static fn (array $bucket): int => (int) ($bucket['search_count'] ?? 0),
                $rawAnalysis['budget_ranges'],
            ));

            $budgetRanges = array_map(
                static function (array $bucket) use ($totalBucketSearches): array {
                    $count = (int) ($bucket['search_count'] ?? 0);
                    $min = (int) ($bucket['price_range'] ?? 0);

                    return [
                        'price_range' => $min,
                        'label' => (string) ($bucket['label'] ?? ''),
                        'search_count' => $count,
                        'count' => $count,
                        'percentage' => $totalBucketSearches > 0
                            ? round(($count / $totalBucketSearches) * 100.0, 1)
                            : 0.0,
                        'min' => $min,
                        'max' => $min + 499,
                    ];
                },
                $rawAnalysis['budget_ranges'],
            );

            $citiesAnalysis[$city] = [
                'city' => $city,
                'total_searches' => (int) ($rawAnalysis['stats']['total_searches'] ?? 0),
                'avg_budget' => (int) ($rawAnalysis['stats']['avg_budget'] ?? 0),
                'min_budget' => (int) ($rawAnalysis['stats']['min_budget'] ?? 0),
                'max_budget' => (int) ($rawAnalysis['stats']['max_budget'] ?? 0),
                'search_days' => (int) ($rawAnalysis['stats']['search_days'] ?? 0),
                'avg_room_price' => $roomStats['avg_room_price'],
                'total_rooms' => $roomStats['total_rooms'],
                'available_rooms' => $roomStats['available_rooms'],
                'period_days' => 30,
                'amenity_demand' => $amenityDemand,
                'budget_ranges' => $budgetRanges,
                'stats' => $rawAnalysis['stats'],
                'amenities' => $rawAnalysis['amenities'],
                'ai_model' => ApiResponse::modelWeights($rawAnalysis['ai_model']),
            ];

            $rawStatus = $this->pricingEngine->getCityModelStatus($city);
            $formattedLegacy = ApiResponse::modelWeights($rawStatus['legacy']);
            $formattedTiers = [];
            $hasTrainedTiered = false;
            $latestTrainedAt = $formattedLegacy['last_trained'];

            foreach ($rawStatus['tiers'] as $tierKey => $tierModel) {
                $formattedTier = ApiResponse::modelWeights($tierModel);
                $formattedTiers[$tierKey] = $formattedTier;

                if ($formattedTier['is_trained']) {
                    $hasTrainedTiered = true;
                }

                if (
                    $formattedTier['last_trained'] !== null
                    && ($latestTrainedAt === null || $formattedTier['last_trained'] > $latestTrainedAt)
                ) {
                    $latestTrainedAt = $formattedTier['last_trained'];
                }
            }

            $isTrained = $formattedLegacy['is_trained'] || $hasTrainedTiered;
            $mode = $hasTrainedTiered
                ? 'tiered_ml'
                : ($formattedLegacy['is_trained'] ? 'legacy_ml' : 'fallback');

            $modelStatus[$city] = [
                'city' => $city,
                'total_samples' => (int) $rawStatus['total_samples'],
                'is_trained' => $isTrained,
                'mode' => $mode,
                'last_trained' => $latestTrainedAt,
                'legacy_model' => $formattedLegacy,
                'legacy' => $formattedLegacy,
                'tiered_models' => $formattedTiers,
                'tiers' => $formattedTiers,
                'tier_sample_counts' => $rawStatus['samples_by_tier'],
                'samples_by_tier' => $rawStatus['samples_by_tier'],
                'tier_stats' => $rawStatus['tier_stats'],
            ];
        }

        return ApiResponse::success([
            'boarding_houses' => $bhGroups,
            'cities_analysis' => $citiesAnalysis === [] ? (object) [] : $citiesAnalysis,
            'model_status' => $modelStatus === [] ? (object) [] : $modelStatus,
        ], 'Pricing insights loaded successfully.');
    }
}
