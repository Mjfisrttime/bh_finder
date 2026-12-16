<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\TrainModelsRequest;
use App\Models\Room;
use App\Services\AI\AITrainingOrchestratorService;
use App\Services\AI\RoomTierClassifierService;
use App\Support\ApiResponse;
use Illuminate\Contracts\Cache\LockTimeoutException;
use Illuminate\Http\JsonResponse;

class AdminAiController extends Controller
{
    public function __construct(
        private readonly AITrainingOrchestratorService $orchestrator,
    ) {}

    public function status(): JsonResponse
    {
        $raw = $this->orchestrator->getAdminAiStatus();

        $cityRoomCountRows = Room::query()
            ->join('boarding_houses', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->selectRaw('LOWER(TRIM(boarding_houses.city)) as city_key, COUNT(*) as total_rooms')
            ->groupByRaw('LOWER(TRIM(boarding_houses.city))')
            ->get();

        /** @var array<string, int> $cityRoomCounts */
        $cityRoomCounts = [];
        foreach ($cityRoomCountRows as $row) {
            $cityKey = (string) $row->city_key;
            if ($cityKey !== '') {
                $cityRoomCounts[$cityKey] = (int) $row->total_rooms;
            }
        }

        $formattedCities = [];
        $trainedCitiesCount = 0;

        foreach ($raw['cities'] as $cityData) {
            $city = (string) $cityData['city'];
            $formattedLegacy = ApiResponse::modelWeights($cityData['legacy_model']);
            $formattedTiered = [];
            $hasTrainedTiered = false;
            $latestTrainedAt = $formattedLegacy['last_trained'];

            foreach ($cityData['tiered_models'] as $tierKey => $tierModel) {
                $formattedTier = ApiResponse::modelWeights($tierModel);
                $formattedTiered[$tierKey] = $formattedTier;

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
            if ($isTrained) {
                $trainedCitiesCount++;
            }

            $byTier = $cityData['tier_stats']['by_tier'] ?? [];
            $tierCounts = [
                RoomTierClassifierService::TIER_LOW => (int) ($byTier[RoomTierClassifierService::TIER_LOW]['count'] ?? 0),
                RoomTierClassifierService::TIER_MID => (int) ($byTier[RoomTierClassifierService::TIER_MID]['count'] ?? 0),
                RoomTierClassifierService::TIER_HIGH => (int) ($byTier[RoomTierClassifierService::TIER_HIGH]['count'] ?? 0),
            ];

            $totalRooms = (int) ($cityRoomCounts[mb_strtolower($city)] ?? ($cityData['tier_stats']['total'] ?? 0));

            $formattedCities[] = [
                'city' => $city,
                'training_samples' => (int) $cityData['total_samples'],
                'total_samples' => (int) $cityData['total_samples'],
                'total_rooms' => $totalRooms,
                'tier_counts' => $tierCounts,
                'tier_sample_counts' => $cityData['samples_by_tier'],
                'samples_by_tier' => $cityData['samples_by_tier'],
                'legacy_model' => $formattedLegacy,
                'tiered_models' => $formattedTiered,
                'tier_stats' => $cityData['tier_stats'],
                'should_train' => $cityData['should_train'],
                'is_trained' => $isTrained,
                'last_trained' => $latestTrainedAt,
            ];
        }

        return ApiResponse::success([
            'cities' => $formattedCities,
            'training_logs' => $raw['recent_logs'],
            'recent_logs' => $raw['recent_logs'],
            'total_training_samples' => (int) $raw['summary']['total_training_samples'],
            'trained_cities_count' => $trainedCitiesCount,
            'trained_cities' => $trainedCitiesCount,
            'summary' => $raw['summary'],
        ], 'AI model status retrieved successfully.');
    }

    public function train(TrainModelsRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $city = isset($validated['city']) && trim((string) $validated['city']) !== ''
            ? trim((string) $validated['city'])
            : null;
        $reclassify = array_key_exists('reclassify_rooms', $validated) && $validated['reclassify_rooms'] !== null
            ? (bool) $validated['reclassify_rooms']
            : true;

        try {
            if ($city !== null) {
                $results = [$city => $this->orchestrator->trainCity($city, $reclassify)];
                $citiesProcessed = 1;
            } else {
                $report = $this->orchestrator->trainAllCities($reclassify);
                $results = $report['results'];
                $citiesProcessed = (int) $report['cities_processed'];
            }
        } catch (LockTimeoutException) {
            return ApiResponse::error('Model training is already in progress. Please try again shortly.', 409);
        }

        $citiesTrained = [];
        $modelsTrained = 0;
        $modelsSkipped = 0;
        $roomsReclassified = 0;

        foreach ($results as $cityName => $cityReport) {
            $roomsReclassified += (int) ($cityReport['classification']['classified'] ?? 0);

            $cityTrained = 0;
            $citySkipped = 0;

            if (! empty($cityReport['legacy']['success'])) {
                $cityTrained++;
            } else {
                $citySkipped++;
            }

            foreach ($cityReport['tiers'] ?? [] as $tierResult) {
                if (! empty($tierResult['success'])) {
                    $cityTrained++;
                } else {
                    $citySkipped++;
                }
            }

            $modelsTrained += $cityTrained;
            $modelsSkipped += $citySkipped;

            if ($cityTrained > 0) {
                $citiesTrained[] = (string) $cityName;
            }
        }

        if ($modelsTrained === 0) {
            $message = $city !== null
                ? "No models met minimum sample thresholds for {$city} ({$modelsSkipped} skipped)."
                : "No models met minimum sample thresholds across processed cities ({$modelsSkipped} skipped).";
        } else {
            $message = $city !== null
                ? "AI model training completed for {$city} ({$modelsTrained} trained, {$modelsSkipped} skipped)."
                : "AI model training completed for all cities ({$modelsTrained} trained, {$modelsSkipped} skipped).";
        }

        return ApiResponse::success([
            'success' => true,
            'cities_trained' => $citiesTrained,
            'cities_processed' => $citiesProcessed,
            'models_trained' => $modelsTrained,
            'models_skipped' => $modelsSkipped,
            'rooms_reclassified' => $roomsReclassified,
            'results' => $results,
        ], $message);
    }
}
