<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\RoomTierClassification;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class RoomTierClassifierService
{
    public const TIER_LOW = 'LOW';

    public const TIER_MID = 'MID';

    public const TIER_HIGH = 'HIGH';

    public const SCORE_LOW_MAX = 0.33;

    public const SCORE_MID_MAX = 0.67;

    /** @var list<string> */
    private const AMENITY_KEYS = ['wifi', 'ac', 'bathroom', 'kitchen', 'parking'];

    /**
     * Map internal tier code to user-facing display label.
     */
    public function tierLabel(?string $tier): string
    {
        return match (strtoupper((string) $tier)) {
            self::TIER_LOW => 'BASIC',
            self::TIER_MID => 'STANDARD',
            self::TIER_HIGH => 'PREMIUM',
            default => 'STANDARD',
        };
    }

    /**
     * Compute tier classification for a room without persisting to DB.
     *
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     price_percentile: float,
     *     city: string
     * }
     */
    public function classifyRoom(Room $room): array
    {
        $room->loadMissing('boardingHouse');
        $city = trim((string) ($room->boardingHouse?->city ?? ''));

        $cityPrices = $city !== ''
            ? Room::query()
                ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
                ->whereRaw('LOWER(boarding_houses.city) = ?', [mb_strtolower($city)])
                ->where('rooms.status', 'available')
                ->pluck('rooms.price')
                ->map(static fn ($price): float => (float) $price)
                ->all()
            : [];

        return $this->computeClassification($room, $cityPrices, $city);
    }

    /**
     * Always recompute and atomically upsert a room's tier classification.
     *
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     price_percentile: float,
     *     city: string,
     *     cached: bool
     * }
     */
    public function classifyAndSave(Room $room): array
    {
        $result = $this->classifyRoom($room);
        $now = Carbon::now();

        RoomTierClassification::query()->upsert(
            [[
                'room_id' => $room->id,
                'city' => $result['city'],
                'amenity_count' => $result['amenity_count'],
                'quality_score' => $result['quality_score'],
                'assigned_tier' => $result['tier'],
                'classified_at' => $now->format('Y-m-d H:i:s'),
            ]],
            ['room_id'],
            ['city', 'amenity_count', 'quality_score', 'assigned_tier', 'classified_at'],
        );

        $room->unsetRelation('tierClassification');

        return [
            ...$result,
            'cached' => false,
        ];
    }

    /**
     * Read-through cached room classification.
     *
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     cached: bool
     * }
     */
    public function getClassification(Room $room): array
    {
        $cached = $room->relationLoaded('tierClassification')
            ? $room->tierClassification
            : RoomTierClassification::query()->find($room->id);

        if ($cached !== null) {
            return [
                'tier' => $cached->assigned_tier,
                'tier_label' => $this->tierLabel($cached->assigned_tier),
                'quality_score' => round((float) $cached->quality_score, 2),
                'amenity_count' => (int) $cached->amenity_count,
                'cached' => true,
            ];
        }

        $saved = $this->classifyAndSave($room);

        return [
            'tier' => $saved['tier'],
            'tier_label' => $saved['tier_label'],
            'quality_score' => $saved['quality_score'],
            'amenity_count' => $saved['amenity_count'],
            'cached' => false,
        ];
    }

    /**
     * Classify and upsert all available rooms in a city in a single transaction.
     *
     * @return array{city: string, classified: int, low: int, mid: int, high: int}
     */
    public function classifyAllRoomsInCity(string $city): array
    {
        $city = trim($city);

        $rooms = Room::query()
            ->with('boardingHouse')
            ->where('status', 'available')
            ->whereHas('boardingHouse', static function ($query) use ($city): void {
                $query->whereRaw('LOWER(city) = ?', [mb_strtolower($city)]);
            })
            ->get();

        if ($rooms->isEmpty()) {
            return [
                'city' => $city,
                'classified' => 0,
                'low' => 0,
                'mid' => 0,
                'high' => 0,
            ];
        }

        $cityPrices = $rooms
            ->map(static fn (Room $room): float => (float) $room->price)
            ->all();

        $counts = [
            self::TIER_LOW => 0,
            self::TIER_MID => 0,
            self::TIER_HIGH => 0,
        ];

        $timestamp = Carbon::now()->format('Y-m-d H:i:s');
        $upsertRows = [];

        foreach ($rooms as $room) {
            $classification = $this->computeClassification($room, $cityPrices, $city);
            $counts[$classification['tier']]++;

            $upsertRows[] = [
                'room_id' => $room->id,
                'city' => $city,
                'amenity_count' => $classification['amenity_count'],
                'quality_score' => $classification['quality_score'],
                'assigned_tier' => $classification['tier'],
                'classified_at' => $timestamp,
            ];
        }

        DB::transaction(static function () use ($upsertRows): void {
            RoomTierClassification::query()->upsert(
                $upsertRows,
                ['room_id'],
                ['city', 'amenity_count', 'quality_score', 'assigned_tier', 'classified_at'],
            );
        });

        return [
            'city' => $city,
            'classified' => $rooms->count(),
            'low' => $counts[self::TIER_LOW],
            'mid' => $counts[self::TIER_MID],
            'high' => $counts[self::TIER_HIGH],
        ];
    }

    /**
     * Non-persistent tier preview using amenities and neutral midpoint price percentile (0.5).
     *
     * @param  array<string, mixed>  $amenities
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     city: string
     * }
     */
    public function estimateTierFromAmenities(array $amenities, BoardingHouse $bh): array
    {
        $amenityCount = 0;

        foreach (self::AMENITY_KEYS as $key) {
            $present = array_key_exists('has_'.$key, $amenities)
                ? ! empty($amenities['has_'.$key])
                : ! empty($amenities[$key]);

            if ($present) {
                $amenityCount++;
            }
        }

        $pricePercentile = 0.5;
        $qualityScore = max(0.0, min(1.0, (($amenityCount / 5.0) * 0.6) + ($pricePercentile * 0.4)));
        $tier = $this->tierFromScore($qualityScore);

        return [
            'tier' => $tier,
            'tier_label' => $this->tierLabel($tier),
            'quality_score' => round($qualityScore, 2),
            'amenity_count' => $amenityCount,
            'city' => trim((string) $bh->city),
        ];
    }

    /**
     * Get per-tier counts and average quality scores for a city.
     *
     * @return array{
     *     city: string,
     *     total: int,
     *     by_tier: array<string, array{tier_label: string, count: int, avg_quality_score: float}>
     * }
     */
    public function getTierStats(string $city): array
    {
        $city = trim($city);

        $rows = RoomTierClassification::query()
            ->selectRaw('assigned_tier, COUNT(*) as count, AVG(quality_score) as avg_score')
            ->whereRaw('LOWER(city) = ?', [mb_strtolower($city)])
            ->groupBy('assigned_tier')
            ->get()
            ->keyBy('assigned_tier');

        $byTier = [];
        $total = 0;

        foreach ([self::TIER_LOW, self::TIER_MID, self::TIER_HIGH] as $tier) {
            $row = $rows->get($tier);
            $count = (int) ($row?->count ?? 0);
            $avgScore = $count > 0 ? round((float) $row->avg_score, 2) : 0.0;

            $byTier[$tier] = [
                'tier_label' => $this->tierLabel($tier),
                'count' => $count,
                'avg_quality_score' => $avgScore,
            ];
            $total += $count;
        }

        return [
            'city' => $city,
            'total' => $total,
            'by_tier' => $byTier,
        ];
    }

    /**
     * Compute midpoint price percentile and quality score for a room against city prices.
     *
     * @param  list<float>  $cityPrices
     * @return array{
     *     tier: string,
     *     tier_label: string,
     *     quality_score: float,
     *     amenity_count: int,
     *     price_percentile: float,
     *     city: string
     * }
     */
    private function computeClassification(Room $room, array $cityPrices, string $city): array
    {
        $amenityCount = $room->amenityCount();
        $roomPrice = (float) $room->price;
        $total = count($cityPrices);

        if ($total <= 1) {
            $pricePercentile = 0.5;
        } else {
            $countBelow = 0;
            $countEqual = 0;

            foreach ($cityPrices as $price) {
                if (abs($price - $roomPrice) < 0.0001) {
                    $countEqual++;
                } elseif ($price < $roomPrice) {
                    $countBelow++;
                }
            }

            $pricePercentile = max(0.0, min(1.0, ($countBelow + (0.5 * $countEqual)) / $total));
        }

        $qualityScore = max(0.0, min(1.0, (($amenityCount / 5.0) * 0.6) + ($pricePercentile * 0.4)));
        $tier = $this->tierFromScore($qualityScore);

        return [
            'tier' => $tier,
            'tier_label' => $this->tierLabel($tier),
            'quality_score' => round($qualityScore, 2),
            'amenity_count' => $amenityCount,
            'price_percentile' => round($pricePercentile, 4),
            'city' => $city,
        ];
    }

    private function tierFromScore(float $qualityScore): string
    {
        if ($qualityScore < self::SCORE_LOW_MAX) {
            return self::TIER_LOW;
        }

        if ($qualityScore < self::SCORE_MID_MAX) {
            return self::TIER_MID;
        }

        return self::TIER_HIGH;
    }
}
