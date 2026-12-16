<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\SearchLog;
use App\Models\TrainingData;
use Illuminate\Support\Carbon;

class HybridPricingEngineService
{
    public const DEFAULT_BASELINE_PRICE = 3000;

    public const DEFAULT_SEEKER_BUDGET = 5000.0;

    public const MIN_TIER_AVG_ROOMS = 3;

    public const MIN_SEARCH_LOG_SAMPLES = 5;

    public const AMENITY_ADJUSTMENT_RATE = 0.08;

    /** @var array<string, float> */
    private const TIER_MULTIPLIERS = [
        RoomTierClassifierService::TIER_LOW => 0.75,
        RoomTierClassifierService::TIER_MID => 1.0,
        RoomTierClassifierService::TIER_HIGH => 1.35,
    ];

    /** @var list<string> */
    private const AMENITY_KEYS = ['wifi', 'ac', 'bathroom', 'kitchen', 'parking'];

    /** @var array<string, float> */
    private array $seekerBudgetCache = [];

    /** @var array<string, array<string, mixed>> */
    private array $loadedModelCache = [];

    public function __construct(
        private readonly LinearRegressionModelService $linearModel,
        private readonly RoomTierClassifierService $classifier,
        private readonly AnalyticsEngineService $analytics,
    ) {}

    /**
     * Reset per-request memoization caches (useful when models or search logs mutate in-process).
     */
    public function clearMemoCache(): void
    {
        $this->seekerBudgetCache = [];
        $this->loadedModelCache = [];
    }

    /**
     * Predict recommended price and market alignment insights for an existing room.
     *
     * @return array{
     *     recommended_price: int,
     *     min_price: int,
     *     max_price: int,
     *     confidence: int,
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     method: string,
     *     data_points: int,
     *     price_status: string,
     *     adjustment: array{direction: string, amount: int, percentage: float, text: string}
     * }
     */
    public function predictForRoom(Room $room): array
    {
        $room->loadMissing('boardingHouse');
        $city = trim((string) ($room->boardingHouse?->city ?? ''));

        $classification = $this->classifier->getClassification($room);
        $tier = $classification['tier'];
        $amenityCount = $classification['amenity_count'];

        $amenities = [
            'wifi' => (bool) $room->has_wifi,
            'ac' => (bool) $room->has_ac,
            'bathroom' => (bool) $room->has_bathroom,
            'kitchen' => (bool) $room->has_kitchen,
            'parking' => (bool) $room->has_parking,
        ];

        $prediction = $this->runFallbackPipeline(
            city: $city,
            tier: $tier,
            amenities: $amenities,
            amenityCount: $amenityCount,
            excludeRoomId: $room->id,
        );

        $recommendedPrice = $prediction['price'];
        $currentPrice = (float) $room->price;
        $priceStatus = $this->getPriceStatus($currentPrice, (float) $recommendedPrice);

        return [
            'recommended_price' => $recommendedPrice,
            'min_price' => (int) round($recommendedPrice * 0.85),
            'max_price' => (int) round($recommendedPrice * 1.15),
            'confidence' => $prediction['confidence'],
            'tier' => $tier,
            'tier_label' => $classification['tier_label'],
            'quality_score' => $classification['quality_score'],
            'amenity_count' => $amenityCount,
            'method' => $prediction['method'],
            'data_points' => $prediction['samples'],
            'price_status' => $priceStatus,
            'adjustment' => $this->buildAdjustment($currentPrice, (float) $recommendedPrice, $priceStatus),
        ];
    }

    /**
     * Real-time non-persistent price preview for room create/edit forms.
     *
     * @param  array<string, mixed>  $amenities
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     price: int,
     *     min_price: int,
     *     max_price: int,
     *     confidence: int,
     *     mode: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     samples: int,
     *     method: string
     * }
     */
    public function predictPreview(BoardingHouse $bh, array $amenities, int $capacity = 1): array
    {
        $estimate = $this->classifier->estimateTierFromAmenities($amenities, $bh);
        $normalizedAmenities = $this->normalizeAmenities($amenities);

        $prediction = $this->runFallbackPipeline(
            city: $estimate['city'],
            tier: $estimate['tier'],
            amenities: $normalizedAmenities,
            amenityCount: $estimate['amenity_count'],
            excludeRoomId: null,
        );

        $price = $prediction['price'];

        return [
            'tier' => $estimate['tier'],
            'tier_label' => $estimate['tier_label'],
            'price' => $price,
            'min_price' => (int) round($price * 0.85),
            'max_price' => (int) round($price * 1.15),
            'confidence' => $prediction['confidence'],
            'mode' => $prediction['method'],
            'quality_score' => $estimate['quality_score'],
            'amenity_count' => $estimate['amenity_count'],
            'samples' => $prediction['samples'],
            'method' => $prediction['method'],
        ];
    }

    /**
     * Return comprehensive legacy + tiered AI model status, sample counts, and tier breakdown for a city.
     *
     * @return array{
     *     city: string,
     *     total_samples: int,
     *     samples_by_tier: array<string, int>,
     *     legacy: array<string, mixed>,
     *     tiers: array<string, array<string, mixed>>,
     *     tier_stats: array<string, mixed>
     * }
     */
    public function getCityModelStatus(string $city): array
    {
        $city = trim($city);
        $cityLower = mb_strtolower($city);
        $legacy = $this->loadCachedModel($city, null);

        $tiers = [];
        foreach (LinearRegressionModelService::VALID_TIERS as $tier) {
            $tiers[$tier] = $this->loadCachedModel($city, $tier);
        }

        $totalSamples = TrainingData::query()
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->count();
        $tierCounts = TrainingData::query()
            ->selectRaw('tier, COUNT(*) as count')
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->whereNotNull('tier')
            ->groupBy('tier')
            ->pluck('count', 'tier');

        $samplesByTier = [
            RoomTierClassifierService::TIER_LOW => (int) ($tierCounts[RoomTierClassifierService::TIER_LOW] ?? 0),
            RoomTierClassifierService::TIER_MID => (int) ($tierCounts[RoomTierClassifierService::TIER_MID] ?? 0),
            RoomTierClassifierService::TIER_HIGH => (int) ($tierCounts[RoomTierClassifierService::TIER_HIGH] ?? 0),
        ];

        return [
            'city' => $city,
            'total_samples' => $totalSamples,
            'samples_by_tier' => $samplesByTier,
            'legacy' => $legacy,
            'tiers' => $tiers,
            'tier_stats' => $this->classifier->getTierStats($city),
        ];
    }

    /**
     * Symmetric price alignment status comparing current room price against AI recommendation.
     */
    public function getPriceStatus(float $currentPrice, float $recommendedPrice): string
    {
        if ($recommendedPrice <= 0.0 || $currentPrice <= 0.0) {
            return 'unknown';
        }

        $diffPct = (($currentPrice - $recommendedPrice) / $recommendedPrice) * 100.0;

        if (abs($diffPct) <= 10.0) {
            return 'optimal';
        }

        return $diffPct > 10.0 ? 'high' : 'low';
    }

    /**
     * Unified 4-stage hybrid pricing fallback pipeline (zero target leakage from rooms.price).
     *
     * @param  array{wifi: bool, ac: bool, bathroom: bool, kitchen: bool, parking: bool}  $amenities
     * @return array{price: int, confidence: int, method: string, samples: int}
     */
    private function runFallbackPipeline(
        string $city,
        string $tier,
        array $amenities,
        int $amenityCount,
        ?int $excludeRoomId,
    ): array {
        $seekerBudget = $this->resolveSeekerBudget($city);
        $mlFeatures = [
            'budget' => $seekerBudget,
            'wifi' => $amenities['wifi'],
            'ac' => $amenities['ac'],
            'bathroom' => $amenities['bathroom'],
            'kitchen' => $amenities['kitchen'],
            'parking' => $amenities['parking'],
        ];

        $cityLower = mb_strtolower($city);

        // Stage 1: Tier-specific Linear Regression model (>= 10 samples)
        $tierModel = $this->loadCachedModel($city, $tier);
        if ($tierModel['can_predict']) {
            $predicted = $this->linearModel->predictFromLoadedModel($tierModel, $mlFeatures);
            if ($predicted !== null) {
                return [
                    'price' => $predicted,
                    'confidence' => $this->calculateMlConfidence(
                        $tierModel['training_samples'],
                        $tierModel['final_error'],
                        95,
                    ),
                    'method' => 'ml_tiered',
                    'samples' => $tierModel['training_samples'],
                ];
            }
        }

        // Stage 2: Legacy City-wide Linear Regression model (>= 20 samples, confidence capped at 75)
        $legacyModel = $this->loadCachedModel($city, null);
        if ($legacyModel['can_predict']) {
            $predicted = $this->linearModel->predictFromLoadedModel($legacyModel, $mlFeatures);
            if ($predicted !== null) {
                return [
                    'price' => $predicted,
                    'confidence' => $this->calculateMlConfidence(
                        $legacyModel['training_samples'],
                        $legacyModel['final_error'],
                        75,
                    ),
                    'method' => 'ml_legacy',
                    'samples' => $legacyModel['training_samples'],
                ];
            }
        }

        // Stage 3a: Tier peer-room average (>= 3 rooms in city & tier)
        $tierAvgQuery = Room::query()
            ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->join('room_tier_classifications', 'rooms.id', '=', 'room_tier_classifications.room_id')
            ->selectRaw('AVG(rooms.price) as avg_price, AVG(room_tier_classifications.amenity_count) as avg_amenities, COUNT(*) as room_count')
            ->whereRaw('LOWER(boarding_houses.city) = ?', [$cityLower])
            ->where('room_tier_classifications.assigned_tier', $tier);

        if ($excludeRoomId !== null) {
            $tierAvgQuery->where('rooms.id', '!=', $excludeRoomId);
        }

        $tierAvg = $tierAvgQuery->first();
        $tierRoomCount = (int) ($tierAvg?->room_count ?? 0);

        if ($tierRoomCount >= self::MIN_TIER_AVG_ROOMS && $tierAvg?->avg_price !== null) {
            $basePrice = (float) $tierAvg->avg_price;
            $avgAmenities = $tierAvg->avg_amenities !== null ? (float) $tierAvg->avg_amenities : 2.5;
            $amenityFactor = max(0.5, 1.0 + (($amenityCount - $avgAmenities) * self::AMENITY_ADJUSTMENT_RATE));
            $adjustedPrice = $this->clampPrice($basePrice * $amenityFactor);

            return [
                'price' => $adjustedPrice,
                'confidence' => (int) max(25, min(65, round(($tierRoomCount / 20) * 65))),
                'method' => 'tier_avg',
                'samples' => $tierRoomCount,
            ];
        }

        // Stage 3b: City peer-room average (with tier multiplier & amenity adjustment)
        $cityAvgQuery = Room::query()
            ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->selectRaw('
                AVG(rooms.price) as avg_price,
                AVG(
                    (CASE WHEN rooms.has_wifi = 1 THEN 1 ELSE 0 END) +
                    (CASE WHEN rooms.has_ac = 1 THEN 1 ELSE 0 END) +
                    (CASE WHEN rooms.has_bathroom = 1 THEN 1 ELSE 0 END) +
                    (CASE WHEN rooms.has_kitchen = 1 THEN 1 ELSE 0 END) +
                    (CASE WHEN rooms.has_parking = 1 THEN 1 ELSE 0 END)
                ) as avg_amenities,
                COUNT(*) as room_count
            ')
            ->whereRaw('LOWER(boarding_houses.city) = ?', [$cityLower]);

        if ($excludeRoomId !== null) {
            $cityAvgQuery->where('rooms.id', '!=', $excludeRoomId);
        }

        $cityAvg = $cityAvgQuery->first();
        $cityRoomCount = (int) ($cityAvg?->room_count ?? 0);

        if ($cityRoomCount >= 1 && $cityAvg?->avg_price !== null) {
            $basePrice = (float) $cityAvg->avg_price;
            $avgAmenities = $cityAvg->avg_amenities !== null ? (float) $cityAvg->avg_amenities : 2.5;
            $tierMultiplier = self::TIER_MULTIPLIERS[$tier] ?? 1.0;
            $amenityFactor = max(0.5, 1.0 + (($amenityCount - $avgAmenities) * self::AMENITY_ADJUSTMENT_RATE));
            $adjustedPrice = $this->clampPrice($basePrice * $tierMultiplier * $amenityFactor);

            return [
                'price' => $adjustedPrice,
                'confidence' => (int) max(20, min(55, round(($cityRoomCount / 20) * 55))),
                'method' => 'city_avg',
                'samples' => $cityRoomCount,
            ];
        }

        // Stage 4a: 365-day search_logs filtered average (>= 5 rows)
        $since = Carbon::now()->subDays(365);
        $searchQuery = SearchLog::query()
            ->selectRaw('AVG(budget) as avg_budget, COUNT(*) as data_points')
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->where('searched_at', '>=', $since)
            ->whereNotNull('budget')
            ->where('budget', '>', 0);

        foreach (self::AMENITY_KEYS as $key) {
            if ($amenities[$key]) {
                $searchQuery->where('wants_'.$key, true);
            }
        }

        $searchStats = $searchQuery->first();
        $searchPoints = (int) ($searchStats?->data_points ?? 0);

        if ($searchPoints >= self::MIN_SEARCH_LOG_SAMPLES && $searchStats?->avg_budget !== null) {
            return [
                'price' => $this->clampPrice((float) $searchStats->avg_budget),
                'confidence' => (int) max(15, min(50, round(($searchPoints / 50) * 50))),
                'method' => 'search_logs',
                'samples' => $searchPoints,
            ];
        }

        // Stage 4b: Neutral baseline fallback
        return [
            'price' => self::DEFAULT_BASELINE_PRICE,
            'confidence' => 10,
            'method' => 'baseline',
            'samples' => 0,
        ];
    }

    /**
     * Load a regression model with per-request memoization keyed on (normalized city, tier).
     *
     * @return array<string, mixed>
     */
    private function loadCachedModel(string $city, ?string $tier): array
    {
        $cacheKey = mb_strtolower(trim($city)).'|'.($tier !== null ? strtoupper(trim($tier)) : 'LEGACY');

        if (! array_key_exists($cacheKey, $this->loadedModelCache)) {
            $this->loadedModelCache[$cacheKey] = $this->linearModel->loadModel($city, $tier);
        }

        return $this->loadedModelCache[$cacheKey];
    }

    /**
     * Resolve city 30-day average seeker budget without touching rooms.price (prevents target leakage).
     */
    private function resolveSeekerBudget(string $city): float
    {
        if ($city === '') {
            return self::DEFAULT_SEEKER_BUDGET;
        }

        $cacheKey = mb_strtolower(trim($city));
        if (array_key_exists($cacheKey, $this->seekerBudgetCache)) {
            return $this->seekerBudgetCache[$cacheKey];
        }

        $budgetStats = $this->analytics->getAverageBudgetByCity($city, 30);
        $avgBudget = (float) ($budgetStats['avg_budget'] ?? 0);

        return $this->seekerBudgetCache[$cacheKey] = $avgBudget > 0.0
            ? $avgBudget
            : self::DEFAULT_SEEKER_BUDGET;
    }

    private function calculateMlConfidence(int $samples, float $finalError, int $maxConfidence): int
    {
        $sampleConfidence = (int) round(sqrt(max(0, $samples) / 100.0) * 100.0);
        $base = max(25, min($maxConfidence, $sampleConfidence));
        $errorBoost = $finalError < 0.05 ? 5 : ($finalError < 0.10 ? 3 : 0);

        return max(0, min($maxConfidence, $base + $errorBoost));
    }

    private function clampPrice(float $price): int
    {
        return (int) round(max(
            (float) LinearRegressionModelService::PRICE_MIN,
            min((float) LinearRegressionModelService::PRICE_MAX, $price),
        ));
    }

    /**
     * @param  array<string, mixed>  $amenities
     * @return array{wifi: bool, ac: bool, bathroom: bool, kitchen: bool, parking: bool}
     */
    private function normalizeAmenities(array $amenities): array
    {
        $normalized = [];

        foreach (self::AMENITY_KEYS as $key) {
            $normalized[$key] = array_key_exists('has_'.$key, $amenities)
                ? ! empty($amenities['has_'.$key])
                : ! empty($amenities[$key]);
        }

        return $normalized;
    }

    /**
     * @return array{direction: string, amount: int, percentage: float, text: string}
     */
    private function buildAdjustment(float $currentPrice, float $recommendedPrice, string $priceStatus): array
    {
        if ($priceStatus === 'unknown' || $recommendedPrice <= 0.0) {
            return [
                'direction' => 'none',
                'amount' => 0,
                'percentage' => 0.0,
                'text' => 'Not enough data to recommend — keep monitoring.',
            ];
        }

        $absDiff = (int) round(abs($recommendedPrice - $currentPrice));
        $percentage = round((abs($recommendedPrice - $currentPrice) / $recommendedPrice) * 100.0, 1);

        if ($priceStatus === 'low') {
            return [
                'direction' => 'increase',
                'amount' => $absDiff,
                'percentage' => $percentage,
                'text' => 'Increase price by ₱'.number_format($absDiff)." (+{$percentage}%) to match market value.",
            ];
        }

        if ($priceStatus === 'high') {
            return [
                'direction' => 'decrease',
                'amount' => $absDiff,
                'percentage' => $percentage,
                'text' => 'Consider lowering price by ₱'.number_format($absDiff)." (-{$percentage}%) to attract more seekers.",
            ];
        }

        return [
            'direction' => 'keep',
            'amount' => 0,
            'percentage' => 0.0,
            'text' => 'Your price is well-aligned with AI market prediction.',
        ];
    }
}
