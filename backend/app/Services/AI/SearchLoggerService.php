<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\Room;
use App\Models\SearchLog;
use App\Models\TrainingData;
use Illuminate\Support\Carbon;

class SearchLoggerService
{
    public const MIN_VALID_TRAINING_PRICE = 500;

    public const MAX_VALID_TRAINING_PRICE = 500000;

    public function __construct(
        private readonly RoomTierClassifierService $classifier,
        private readonly AITrainingOrchestratorService $orchestrator,
    ) {}

    /**
     * Persist a seeker search event for analytics and market demand insights.
     *
     * @param  array<string, mixed>  $preferences
     */
    public function logSearch(array $preferences, int $resultsCount, ?int $userId = null): SearchLog
    {
        $rawBudget = $preferences['max_budget'] ?? $preferences['budget'] ?? null;
        $budget = $rawBudget !== null && $rawBudget !== '' ? max(0, (int) $rawBudget) : null;

        return SearchLog::query()->create([
            'user_id' => $userId,
            'city' => trim((string) ($preferences['city'] ?? '')),
            'budget' => $budget,
            'wants_wifi' => $this->extractBool($preferences, 'wifi', 'has_wifi'),
            'wants_ac' => $this->extractBool($preferences, 'ac', 'has_ac'),
            'wants_bathroom' => $this->extractBool($preferences, 'bathroom', 'has_bathroom'),
            'wants_kitchen' => $this->extractBool($preferences, 'kitchen', 'has_kitchen'),
            'wants_parking' => $this->extractBool($preferences, 'parking', 'has_parking'),
            'results_count' => max(0, $resultsCount),
            'searched_at' => Carbon::now(),
        ]);
    }

    /**
     * Log a room click into training_data using the room's actual city (preventing cross-city poisoning)
     * and trigger automatic model retraining when thresholds are satisfied.
     *
     * @param  array<string, mixed>  $searchPreferences
     * @return array{logged: bool, training_triggered: bool, city: string, tier: ?string, message?: string}
     */
    public function logClickTrainingData(Room $room, array $searchPreferences): array
    {
        $room->loadMissing(['boardingHouse', 'tierClassification']);
        $city = trim((string) ($room->boardingHouse?->city ?? ''));
        $roomPrice = (float) $room->price;

        if ($room->status !== 'available') {
            return [
                'logged' => false,
                'training_triggered' => false,
                'city' => $city,
                'tier' => $room->tierClassification?->assigned_tier,
                'message' => 'Cannot log click for an occupied room.',
            ];
        }

        if ($city === '') {
            return [
                'logged' => false,
                'training_triggered' => false,
                'city' => '',
                'tier' => null,
                'message' => 'Room does not belong to a valid city.',
            ];
        }

        if ($roomPrice < self::MIN_VALID_TRAINING_PRICE || $roomPrice > self::MAX_VALID_TRAINING_PRICE) {
            return [
                'logged' => false,
                'training_triggered' => false,
                'city' => $city,
                'tier' => $room->tierClassification?->assigned_tier,
                'message' => 'Room price is outside the valid training range (500–500000).',
            ];
        }

        $classification = $this->classifier->getClassification($room);
        $tier = $classification['tier'];

        $rawBudget = (int) ($searchPreferences['budget'] ?? $searchPreferences['max_budget'] ?? 5000);
        $budget = $rawBudget > 0 ? $rawBudget : 5000;

        TrainingData::query()->create([
            'budget' => $budget,
            'wifi' => $this->extractBool($searchPreferences, 'wifi', 'has_wifi'),
            'ac' => $this->extractBool($searchPreferences, 'ac', 'has_ac'),
            'bathroom' => $this->extractBool($searchPreferences, 'bathroom', 'has_bathroom'),
            'kitchen' => $this->extractBool($searchPreferences, 'kitchen', 'has_kitchen'),
            'parking' => $this->extractBool($searchPreferences, 'parking', 'has_parking'),
            'final_price' => (int) round($roomPrice),
            'city' => $city,
            'logged_at' => Carbon::now(),
            'room_id' => $room->id,
            'tier' => $tier,
        ]);

        $autoTrain = $this->orchestrator->autoTrainIfNeeded($city);

        return [
            'logged' => true,
            'training_triggered' => (bool) ($autoTrain['triggered'] ?? false),
            'city' => $city,
            'tier' => $tier,
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function extractBool(array $data, string $primaryKey, string $fallbackKey): bool
    {
        if (array_key_exists($primaryKey, $data)) {
            return ! empty($data[$primaryKey]);
        }

        return array_key_exists($fallbackKey, $data) && ! empty($data[$fallbackKey]);
    }
}
