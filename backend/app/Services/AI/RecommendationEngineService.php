<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\Room;
use App\Models\RoomTierClassification;
use Illuminate\Support\Collection;

class RecommendationEngineService
{
    public const PRICE_WEIGHT = 0.4;

    public const LOCATION_WEIGHT = 0.3;

    public const AMENITIES_WEIGHT = 0.3;

    /** @var array<string, string> */
    private const AMENITY_MAP = [
        'wifi' => 'has_wifi',
        'ac' => 'has_ac',
        'bathroom' => 'has_bathroom',
        'kitchen' => 'has_kitchen',
        'parking' => 'has_parking',
    ];

    public function __construct(
        private readonly RoomTierClassifierService $classifier,
    ) {}

    /**
     * Calculate weighted AI match score, badge level, and component breakdown for a room.
     *
     * @param  array<string, mixed>  $preferences
     * @return array{
     *     match_score: int,
     *     badge_level: string,
     *     score_breakdown: array{price_score: int, location_score: int, amenity_score: int}
     * }
     */
    public function calculateMatchScore(Room $room, array $preferences): array
    {
        $room->loadMissing('boardingHouse');

        // 1. Price score (40%)
        $priceScore = 0;
        $maxBudget = (float) ($preferences['max_budget'] ?? $preferences['budget'] ?? 0);
        $roomPrice = (float) $room->price;

        if ($maxBudget > 0.0 && $roomPrice > 0.0) {
            $ratio = $maxBudget / $roomPrice;

            if ($ratio >= 1.0) {
                $priceScore = 100;
            } elseif ($ratio >= 0.9) {
                $priceScore = 80;
            } elseif ($ratio >= 0.8) {
                $priceScore = 60;
            } elseif ($ratio >= 0.6) {
                $priceScore = 40;
            } else {
                $priceScore = 0;
            }
        }

        // 2. Location score (30%)
        $locationScore = 0;
        $prefCity = trim((string) ($preferences['city'] ?? ''));
        $roomCity = trim((string) ($room->boardingHouse?->city ?? ''));

        if ($prefCity !== '' && $roomCity !== '' && strcasecmp($roomCity, $prefCity) === 0) {
            $locationScore = 100;
        }

        // 3. Amenities score (30%) — 0 requested amenities scores 100 (fixes legacy 70% cap)
        $wanted = 0;
        $matched = 0;

        foreach (self::AMENITY_MAP as $prefKey => $roomColumn) {
            $requested = array_key_exists($prefKey, $preferences)
                ? ! empty($preferences[$prefKey])
                : (array_key_exists($roomColumn, $preferences) && ! empty($preferences[$roomColumn]));

            if ($requested) {
                $wanted++;
                if ((bool) $room->{$roomColumn}) {
                    $matched++;
                }
            }
        }

        $amenityScore = $wanted === 0
            ? 100
            : (int) round(($matched / $wanted) * 100);

        $weighted = ($priceScore * self::PRICE_WEIGHT)
            + ($locationScore * self::LOCATION_WEIGHT)
            + ($amenityScore * self::AMENITIES_WEIGHT);

        $matchScore = (int) max(0, min(100, round($weighted)));

        return [
            'match_score' => $matchScore,
            'badge_level' => $this->badgeLevel($matchScore),
            'score_breakdown' => [
                'price_score' => $priceScore,
                'location_score' => $locationScore,
                'amenity_score' => $amenityScore,
            ],
        ];
    }

    /**
     * Fetch available rooms with eager-loaded relations, auto-classify missing tiers,
     * score against seeker preferences, and sort descending by match_score then ascending by price.
     *
     * @param  array<string, mixed>  $preferences
     * @return Collection<int, Room>
     */
    public function getRecommendations(array $preferences, int $limit = 100, bool $cityOnly = false): Collection
    {
        $limit = max(1, $limit);
        $prefCity = trim((string) ($preferences['city'] ?? ''));

        $query = Room::query()
            ->with(['boardingHouse', 'tierClassification'])
            ->where('status', 'available');

        if ($cityOnly && $prefCity !== '') {
            $query->whereHas('boardingHouse', static function ($bhQuery) use ($prefCity): void {
                $bhQuery->whereRaw('LOWER(city) = ?', [strtolower($prefCity)]);
            });
        }

        /** @var Collection<int, Room> $rooms */
        $rooms = $query->get();

        if ($rooms->isEmpty()) {
            return collect();
        }

        // Auto-classify any rooms lacking a cached tier classification
        $missingRoomIds = [];
        foreach ($rooms as $room) {
            if ($room->tierClassification === null) {
                $this->classifier->classifyAndSave($room);
                $missingRoomIds[] = $room->id;
            }
        }

        if ($missingRoomIds !== []) {
            $freshClassifications = RoomTierClassification::query()
                ->whereIn('room_id', $missingRoomIds)
                ->get()
                ->keyBy('room_id');

            foreach ($rooms as $room) {
                if ($room->tierClassification === null && $freshClassifications->has($room->id)) {
                    $room->setRelation('tierClassification', $freshClassifications->get($room->id));
                }
            }
        }

        $scored = $rooms->map(function (Room $room) use ($preferences): Room {
            $scoreData = $this->calculateMatchScore($room, $preferences);
            $classification = $room->tierClassification;
            $tier = $classification?->assigned_tier ?? RoomTierClassifierService::TIER_MID;

            $room->setAttribute('tier', $tier);
            $room->setAttribute('tier_label', $this->classifier->tierLabel($tier));
            $room->setAttribute('quality_score', round((float) ($classification?->quality_score ?? 0.5), 2));
            $room->setAttribute('amenity_count', (int) ($classification?->amenity_count ?? $room->amenityCount()));
            $room->setAttribute('match_score', $scoreData['match_score']);
            $room->setAttribute('badge_level', $scoreData['badge_level']);
            $room->setAttribute('score_breakdown', $scoreData['score_breakdown']);

            return $room;
        });

        return $scored
            ->sort(static function (Room $a, Room $b): int {
                $scoreCmp = (int) $b->getAttribute('match_score') <=> (int) $a->getAttribute('match_score');
                if ($scoreCmp !== 0) {
                    return $scoreCmp;
                }

                $priceCmp = (float) $a->price <=> (float) $b->price;
                if ($priceCmp !== 0) {
                    return $priceCmp;
                }

                return $a->id <=> $b->id;
            })
            ->values()
            ->take($limit);
    }

    private function badgeLevel(int $matchScore): string
    {
        if ($matchScore >= 90) {
            return 'perfect';
        }

        if ($matchScore >= 70) {
            return 'high';
        }

        if ($matchScore >= 40) {
            return 'medium';
        }

        return 'low';
    }
}
