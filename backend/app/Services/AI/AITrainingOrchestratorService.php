<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\BoardingHouse;
use App\Models\ModelTrainingLog;
use App\Models\ModelWeight;
use App\Models\ModelWeightTiered;
use App\Models\TrainingData;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;

class AITrainingOrchestratorService
{
    public const MIN_TOTAL_SAMPLES = 20;

    public const NEW_SAMPLES_THRESHOLD = 10;

    public const MIN_HOURS_BETWEEN_TRAINING = 1.0;

    public const TRAINING_LOCK_TTL_SECONDS = 120;

    public const TRAINING_LOCK_BLOCK_SECONDS = 5;

    public function __construct(
        private readonly LinearRegressionModelService $linearModel,
        private readonly RoomTierClassifierService $classifier,
    ) {}

    /**
     * Evaluate whether a city's models should be retrained automatically.
     *
     * @return array{
     *     should_train: bool,
     *     reason: string,
     *     total_samples: int,
     *     new_samples: int,
     *     hours_since_last_train: ?float
     * }
     */
    public function shouldTrain(string $city): array
    {
        $city = trim($city);
        $cityLower = mb_strtolower($city);

        $totalSamples = TrainingData::query()
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->count();

        $model = ModelWeight::query()
            ->whereRaw('LOWER(city) = ?', [$cityLower])
            ->first();

        $newSamples = $model?->last_trained !== null
            ? TrainingData::query()
                ->whereRaw('LOWER(city) = ?', [$cityLower])
                ->where('logged_at', '>', $model->last_trained)
                ->count()
            : $totalSamples;

        if ($totalSamples < self::MIN_TOTAL_SAMPLES) {
            return [
                'should_train' => false,
                'reason' => "Insufficient total samples ({$totalSamples}/".self::MIN_TOTAL_SAMPLES.').',
                'total_samples' => $totalSamples,
                'new_samples' => $newSamples,
                'hours_since_last_train' => null,
            ];
        }

        if ($model === null || $model->last_trained === null) {
            return [
                'should_train' => true,
                'reason' => 'First-time training (no prior model timestamp).',
                'total_samples' => $totalSamples,
                'new_samples' => $newSamples,
                'hours_since_last_train' => null,
            ];
        }

        // Signed difference prevents the legacy DateTime::diff() timezone/future invert bug
        $secondsElapsed = $model->last_trained->diffInSeconds(Carbon::now(), false);
        $hoursElapsed = round($secondsElapsed / 3600.0, 4);

        if ($newSamples >= self::NEW_SAMPLES_THRESHOLD) {
            return [
                'should_train' => true,
                'reason' => "New samples threshold met ({$newSamples}/".self::NEW_SAMPLES_THRESHOLD.').',
                'total_samples' => $totalSamples,
                'new_samples' => $newSamples,
                'hours_since_last_train' => $hoursElapsed,
            ];
        }

        if ($hoursElapsed >= self::MIN_HOURS_BETWEEN_TRAINING) {
            return [
                'should_train' => true,
                'reason' => "Cooldown elapsed ({$hoursElapsed}h >= ".self::MIN_HOURS_BETWEEN_TRAINING.'h).',
                'total_samples' => $totalSamples,
                'new_samples' => $newSamples,
                'hours_since_last_train' => $hoursElapsed,
            ];
        }

        return [
            'should_train' => false,
            'reason' => "Recently trained ({$hoursElapsed}h ago, {$newSamples} new samples).",
            'total_samples' => $totalSamples,
            'new_samples' => $newSamples,
            'hours_since_last_train' => $hoursElapsed,
        ];
    }

    /**
     * Automatically train legacy and eligible tiered models for a city when triggers are met.
     *
     * @return array{
     *     triggered: bool,
     *     city: string,
     *     reason: string,
     *     legacy?: array<string, mixed>,
     *     tiers?: array<string, array<string, mixed>>
     * }
     */
    public function autoTrainIfNeeded(string $city): array
    {
        $city = trim($city);
        $preCheck = $this->shouldTrain($city);

        if (! $preCheck['should_train']) {
            return [
                'triggered' => false,
                'city' => $city,
                'reason' => $preCheck['reason'],
            ];
        }

        $lock = Cache::lock($this->trainingLockKey($city), self::TRAINING_LOCK_TTL_SECONDS);

        if (! $lock->get()) {
            return [
                'triggered' => false,
                'city' => $city,
                'reason' => 'Training already in progress.',
            ];
        }

        try {
            $check = $this->shouldTrain($city);

            if (! $check['should_train']) {
                return [
                    'triggered' => false,
                    'city' => $city,
                    'reason' => $check['reason'],
                ];
            }

            $legacy = $this->linearModel->trainModel($city, null);

            $tierCounts = TrainingData::query()
                ->selectRaw('tier, COUNT(*) as count')
                ->whereRaw('LOWER(city) = ?', [mb_strtolower($city)])
                ->whereNotNull('tier')
                ->groupBy('tier')
                ->pluck('count', 'tier');

            $tierResults = [];
            foreach (LinearRegressionModelService::VALID_TIERS as $tier) {
                if ((int) ($tierCounts[$tier] ?? 0) >= LinearRegressionModelService::MIN_SAMPLES_TIER) {
                    $tierResults[$tier] = $this->linearModel->trainModel($city, $tier);
                }
            }

            return [
                'triggered' => (bool) $legacy['success'],
                'city' => $city,
                'reason' => $check['reason'],
                'legacy' => $legacy,
                'tiers' => $tierResults,
            ];
        } finally {
            $lock->release();
        }
    }

    /**
     * Reclassify rooms (optional) and train legacy plus all tier models for a city.
     *
     * @return array{
     *     city: string,
     *     reclassified: bool,
     *     classification: ?array{city: string, classified: int, low: int, mid: int, high: int},
     *     legacy: array<string, mixed>,
     *     tiers: array<string, array<string, mixed>>
     * }
     */
    public function trainCity(string $city, bool $reclassifyRooms = true): array
    {
        $city = trim($city);
        $lock = Cache::lock($this->trainingLockKey($city), self::TRAINING_LOCK_TTL_SECONDS);

        /** @var array{
         *     city: string,
         *     reclassified: bool,
         *     classification: ?array{city: string, classified: int, low: int, mid: int, high: int},
         *     legacy: array<string, mixed>,
         *     tiers: array<string, array<string, mixed>>
         * } $result
         */
        $result = $lock->block(self::TRAINING_LOCK_BLOCK_SECONDS, function () use ($city, $reclassifyRooms): array {
            $classification = $reclassifyRooms ? $this->classifier->classifyAllRoomsInCity($city) : null;
            $legacy = $this->linearModel->trainModel($city, null);

            $tiers = [];
            foreach (LinearRegressionModelService::VALID_TIERS as $tier) {
                $tiers[$tier] = $this->linearModel->trainModel($city, $tier);
            }

            return [
                'city' => $city,
                'reclassified' => $reclassifyRooms,
                'classification' => $classification,
                'legacy' => $legacy,
                'tiers' => $tiers,
            ];
        });

        return $result;
    }

    /**
     * Train models across every distinct city present in training_data or boarding_houses.
     *
     * @return array{
     *     cities_processed: int,
     *     results: array<string, array<string, mixed>>
     * }
     */
    public function trainAllCities(bool $reclassifyRooms = true): array
    {
        $bhCities = BoardingHouse::query()->select('city')->distinct()->pluck('city');
        $tdCities = TrainingData::query()->select('city')->distinct()->pluck('city');

        $cities = $bhCities
            ->merge($tdCities)
            ->map(static fn ($city): string => trim((string) $city))
            ->filter(static fn (string $city): bool => $city !== '')
            ->unique(static fn (string $city): string => mb_strtolower($city))
            ->sort(static fn (string $a, string $b): int => strcasecmp($a, $b))
            ->values();

        $results = [];
        foreach ($cities as $city) {
            $results[$city] = $this->trainCity($city, $reclassifyRooms);
        }

        return [
            'cities_processed' => $cities->count(),
            'results' => $results,
        ];
    }

    /**
     * Build admin AI dashboard overview: per-city models/samples/tier stats + latest 20 training logs.
     *
     * @return array{
     *     cities: list<array{
     *         city: string,
     *         total_samples: int,
     *         samples_by_tier: array<string, int>,
     *         legacy_model: array<string, mixed>,
     *         tiered_models: array<string, array<string, mixed>>,
     *         tier_stats: array<string, mixed>,
     *         should_train: array<string, mixed>
     *     }>,
     *     recent_logs: list<array{
     *         id: int,
     *         city: string,
     *         tier: ?string,
     *         model_type: string,
     *         samples_used: int,
     *         final_error: ?float,
     *         iterations: ?int,
     *         trained_at: ?string
     *     }>,
     *     summary: array{
     *         total_cities: int,
     *         trained_legacy_models: int,
     *         trained_tiered_models: int,
     *         total_training_samples: int
     *     }
     * }
     */
    public function getAdminAiStatus(): array
    {
        $cities = BoardingHouse::query()->select('city')->distinct()->pluck('city')
            ->merge(TrainingData::query()->select('city')->distinct()->pluck('city'))
            ->merge(ModelWeight::query()->select('city')->distinct()->pluck('city'))
            ->merge(ModelWeightTiered::query()->select('city')->distinct()->pluck('city'))
            ->map(static fn ($city): string => trim((string) $city))
            ->filter(static fn (string $city): bool => $city !== '')
            ->unique(static fn (string $city): string => mb_strtolower($city))
            ->sort(static fn (string $a, string $b): int => strcasecmp($a, $b))
            ->values();

        $citySummaries = [];
        $trainedLegacyCount = 0;
        $trainedTieredCount = 0;
        $totalSamplesAllCities = 0;

        foreach ($cities as $city) {
            $cityLower = mb_strtolower($city);

            $totalSamples = TrainingData::query()
                ->whereRaw('LOWER(city) = ?', [$cityLower])
                ->count();
            $totalSamplesAllCities += $totalSamples;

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

            $legacyModel = $this->linearModel->loadModel($city, null);
            if ($legacyModel['can_predict']) {
                $trainedLegacyCount++;
            }

            $tieredModels = [];
            foreach (LinearRegressionModelService::VALID_TIERS as $tier) {
                $tieredModels[$tier] = $this->linearModel->loadModel($city, $tier);
                if ($tieredModels[$tier]['can_predict']) {
                    $trainedTieredCount++;
                }
            }

            $citySummaries[] = [
                'city' => $city,
                'total_samples' => $totalSamples,
                'samples_by_tier' => $samplesByTier,
                'legacy_model' => $legacyModel,
                'tiered_models' => $tieredModels,
                'tier_stats' => $this->classifier->getTierStats($city),
                'should_train' => $this->shouldTrain($city),
            ];
        }

        $recentLogs = ModelTrainingLog::query()
            ->orderByDesc('trained_at')
            ->orderByDesc('id')
            ->limit(20)
            ->get()
            ->map(static fn (ModelTrainingLog $log): array => [
                'id' => (int) $log->id,
                'city' => $log->city,
                'tier' => $log->tier,
                'model_type' => $log->model_type,
                'samples_used' => (int) $log->samples_used,
                'final_error' => $log->final_error !== null ? (float) $log->final_error : null,
                'iterations' => $log->iterations !== null ? (int) $log->iterations : null,
                'trained_at' => $log->trained_at?->toIso8601String(),
            ])
            ->all();

        return [
            'cities' => $citySummaries,
            'recent_logs' => $recentLogs,
            'summary' => [
                'total_cities' => count($citySummaries),
                'trained_legacy_models' => $trainedLegacyCount,
                'trained_tiered_models' => $trainedTieredCount,
                'total_training_samples' => $totalSamplesAllCities,
            ],
        ];
    }

    private function trainingLockKey(string $city): string
    {
        return 'ai:train:'.sha1(mb_strtolower(trim($city)));
    }
}
