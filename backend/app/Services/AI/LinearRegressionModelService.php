<?php

declare(strict_types=1);

namespace App\Services\AI;

use App\Models\ModelTrainingLog;
use App\Models\ModelWeight;
use App\Models\ModelWeightTiered;
use App\Models\TrainingData;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;

class LinearRegressionModelService
{
    public const MIN_SAMPLES_LEGACY = 20;

    public const MIN_SAMPLES_TIER = 10;

    public const MAX_SAMPLES = 500;

    public const PRICE_MIN = 500;

    public const PRICE_MAX = 10000;

    public const L2_LAMBDA = 0.001;

    public const WEIGHT_CLIP = 10.0;

    public const BINARY_SCALE = 0.5;

    public const EARLY_STOP_PATIENCE = 15;

    public const EARLY_STOP_MIN_DELTA = 1e-6;

    public const MODEL_VERSION = 'v2';

    /** @var list<string> */
    public const VALID_TIERS = ['LOW', 'MID', 'HIGH'];

    /** @var list<string> */
    private const FEATURE_KEYS = ['budget', 'wifi', 'ac', 'bathroom', 'kitchen', 'parking'];

    /** @var list<string> */
    private const AMENITY_KEYS = ['wifi', 'ac', 'bathroom', 'kitchen', 'parking'];

    /**
     * Normalize and validate optional tier input.
     */
    public function normalizeTier(?string $tier): ?string
    {
        if ($tier === null || trim($tier) === '') {
            return null;
        }

        $normalized = strtoupper(trim($tier));

        if (! in_array($normalized, self::VALID_TIERS, true)) {
            throw new InvalidArgumentException("Invalid room tier: {$tier}");
        }

        return $normalized;
    }

    /**
     * Encode raw features into normalized regression inputs.
     *
     * @param  array<string, mixed>  $features
     * @return array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}
     */
    public function encodeFeatures(array $features): array
    {
        $rawBudget = (float) ($features['budget'] ?? 5000);
        if (! is_finite($rawBudget)) {
            $rawBudget = 5000.0;
        }

        $budget = max(0.0, $rawBudget);
        $encoded = [
            'budget' => log1p($budget) / log1p((float) self::PRICE_MAX),
        ];

        foreach (self::AMENITY_KEYS as $key) {
            $present = array_key_exists($key, $features)
                ? ! empty($features[$key])
                : (array_key_exists('has_'.$key, $features) && ! empty($features['has_'.$key]));

            $encoded[$key] = $present ? self::BINARY_SCALE : 0.0;
        }

        return $encoded;
    }

    /**
     * Load persisted weights and status for a city (legacy) or (city, tier) model.
     *
     * @return array{
     *     city: string,
     *     tier: ?string,
     *     weights: array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float},
     *     bias: float,
     *     training_samples: int,
     *     final_error: float,
     *     last_trained: ?string,
     *     model_version: ?string,
     *     can_predict: bool,
     *     min_samples: int
     * }
     */
    public function loadModel(string $city, ?string $tier = null): array
    {
        $city = trim($city);
        $cityLower = mb_strtolower($city);
        $tier = $this->normalizeTier($tier);
        $minSamples = $tier === null ? self::MIN_SAMPLES_LEGACY : self::MIN_SAMPLES_TIER;

        /** @var ModelWeight|ModelWeightTiered|null $row */
        $row = $tier === null
            ? ModelWeight::query()->whereRaw('LOWER(city) = ?', [$cityLower])->first()
            : ModelWeightTiered::query()
                ->whereRaw('LOWER(city) = ?', [$cityLower])
                ->where('tier', $tier)
                ->first();

        $trainingSamples = (int) ($row?->training_samples ?? 0);
        $modelVersion = $row instanceof ModelWeightTiered ? (string) $row->model_version : null;

        $canPredict = $row !== null
            && $trainingSamples >= $minSamples
            && ($tier === null || $modelVersion === self::MODEL_VERSION);

        return [
            'city' => $city,
            'tier' => $tier,
            'weights' => [
                'budget' => (float) ($row?->w_budget ?? 0.0),
                'wifi' => (float) ($row?->w_wifi ?? 0.0),
                'ac' => (float) ($row?->w_ac ?? 0.0),
                'bathroom' => (float) ($row?->w_bathroom ?? 0.0),
                'kitchen' => (float) ($row?->w_kitchen ?? 0.0),
                'parking' => (float) ($row?->w_parking ?? 0.0),
            ],
            'bias' => (float) ($row?->bias ?? 0.0),
            'training_samples' => $trainingSamples,
            'final_error' => (float) ($row?->final_error ?? 0.0),
            'last_trained' => $row?->last_trained?->toIso8601String(),
            'model_version' => $modelVersion,
            'can_predict' => $canPredict,
            'min_samples' => $minSamples,
        ];
    }

    /**
     * Predict a rounded price clamped to [PRICE_MIN, PRICE_MAX], or null if untrained.
     *
     * @param  array<string, mixed>  $features
     */
    public function predictPrice(string $city, array $features, ?string $tier = null): ?int
    {
        $model = $this->loadModel($city, $tier);

        return $this->predictFromLoadedModel($model, $features);
    }

    /**
     * Predict price using an already-loaded model state array (avoids duplicate DB reads).
     *
     * @param  array{
     *     weights: array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float},
     *     bias: float,
     *     can_predict: bool
     * }  $model
     * @param  array<string, mixed>  $features
     */
    public function predictFromLoadedModel(array $model, array $features): ?int
    {
        if (empty($model['can_predict'])) {
            return null;
        }

        $encoded = $this->encodeFeatures($features);
        $raw = $this->rawDotProduct($model['weights'], (float) $model['bias'], $encoded);

        if (! is_finite($raw)) {
            return null;
        }

        $normalized = max(0.0, min(1.0, $raw));
        $price = self::PRICE_MIN + ($normalized * (self::PRICE_MAX - self::PRICE_MIN));

        return (int) round(max((float) self::PRICE_MIN, min((float) self::PRICE_MAX, $price)));
    }

    /**
     * Train a legacy (city-wide) or tiered (city + tier) linear regression model via L2-regularized SGD.
     *
     * @return array{
     *     success: bool,
     *     city: string,
     *     tier: ?string,
     *     samples_used: int,
     *     final_error: ?float,
     *     iterations: int,
     *     weights: array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float},
     *     bias: float,
     *     message: string
     * }
     */
    public function trainModel(
        string $city,
        ?string $tier = null,
        float $learningRate = 0.05,
        int $maxIterations = 500,
    ): array {
        if (! is_finite($learningRate) || $learningRate <= 0.0 || $learningRate > 1.0) {
            throw new InvalidArgumentException('Learning rate must be a finite number in (0, 1].');
        }

        $city = trim($city);
        $cityLower = mb_strtolower($city);
        $tier = $this->normalizeTier($tier);
        $minSamples = $tier === null ? self::MIN_SAMPLES_LEGACY : self::MIN_SAMPLES_TIER;
        $maxIterations = max(1, $maxIterations);
        $zeroWeights = $this->zeroWeights();

        $query = TrainingData::query()
            ->select(['budget', 'wifi', 'ac', 'bathroom', 'kitchen', 'parking', 'final_price'])
            ->whereRaw('LOWER(city) = ?', [$cityLower]);

        if ($tier !== null) {
            $query->where('tier', $tier);
        }

        $rows = $query
            ->orderByDesc('logged_at')
            ->orderByDesc('id')
            ->limit(self::MAX_SAMPLES)
            ->get();

        $sampleCount = $rows->count();

        if ($sampleCount < $minSamples) {
            return [
                'success' => false,
                'city' => $city,
                'tier' => $tier,
                'samples_used' => $sampleCount,
                'final_error' => null,
                'iterations' => 0,
                'weights' => $zeroWeights,
                'bias' => 0.0,
                'message' => "Insufficient training samples ({$sampleCount}/{$minSamples} required).",
            ];
        }

        $priceSpan = (float) (self::PRICE_MAX - self::PRICE_MIN);
        $samples = [];

        foreach ($rows as $row) {
            $samples[] = [
                'x' => $this->encodeFeatures([
                    'budget' => $row->budget,
                    'wifi' => $row->wifi,
                    'ac' => $row->ac,
                    'bathroom' => $row->bathroom,
                    'kitchen' => $row->kitchen,
                    'parking' => $row->parking,
                ]),
                'y' => max(0.0, min(1.0, ((float) $row->final_price - (float) self::PRICE_MIN) / $priceSpan)),
            ];
        }

        $weights = $zeroWeights;
        $bias = 0.0;
        $bestWeights = $weights;
        $bestBias = $bias;
        $bestMse = INF;
        $noImprove = 0;
        $epochsRun = 0;

        for ($epoch = 0; $epoch < $maxIterations; $epoch++) {
            $epochLr = $learningRate / (1.0 + (0.005 * $epoch));
            shuffle($samples);

            foreach ($samples as $sample) {
                $x = $sample['x'];
                $y = $sample['y'];
                $prediction = $this->rawDotProduct($weights, $bias, $x);
                $error = $y - $prediction;

                foreach (self::FEATURE_KEYS as $key) {
                    $updated = $weights[$key] + ($epochLr * (($error * $x[$key]) - (self::L2_LAMBDA * $weights[$key])));
                    if (is_finite($updated)) {
                        $weights[$key] = max(-self::WEIGHT_CLIP, min(self::WEIGHT_CLIP, $updated));
                    }
                }

                $updatedBias = $bias + ($epochLr * $error);
                if (is_finite($updatedBias)) {
                    $bias = max(-self::WEIGHT_CLIP, min(self::WEIGHT_CLIP, $updatedBias));
                }
            }

            $epochsRun++;
            $mse = $this->computeMse($samples, $weights, $bias);

            if ($mse < $bestMse) {
                $improvedSignificantly = ($bestMse - $mse) > self::EARLY_STOP_MIN_DELTA;
                $bestMse = $mse;
                $bestWeights = $weights;
                $bestBias = $bias;

                if ($improvedSignificantly) {
                    $noImprove = 0;
                } else {
                    $noImprove++;
                }
            } else {
                $noImprove++;
            }

            if ($noImprove >= self::EARLY_STOP_PATIENCE) {
                break;
            }
        }

        $finalWeights = [];
        foreach (self::FEATURE_KEYS as $key) {
            $finalWeights[$key] = round($bestWeights[$key], 6);
        }
        $finalBias = round($bestBias, 6);
        $finalError = round(is_finite($bestMse) ? $bestMse : 0.0, 6);

        $this->persistTrainingResult(
            city: $city,
            tier: $tier,
            weights: $finalWeights,
            bias: $finalBias,
            samplesUsed: $sampleCount,
            finalError: $finalError,
            epochsRun: $epochsRun,
        );

        return [
            'success' => true,
            'city' => $city,
            'tier' => $tier,
            'samples_used' => $sampleCount,
            'final_error' => $finalError,
            'iterations' => $epochsRun,
            'weights' => $finalWeights,
            'bias' => $finalBias,
            'message' => 'Model trained and saved successfully.',
        ];
    }

    /**
     * Atomically upsert model weights and append a training log record.
     *
     * @param  array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}  $weights
     */
    private function persistTrainingResult(
        string $city,
        ?string $tier,
        array $weights,
        float $bias,
        int $samplesUsed,
        float $finalError,
        int $epochsRun,
    ): void {
        $now = Carbon::now();
        $timestamp = $now->format('Y-m-d H:i:s');

        DB::transaction(function () use (
            $city,
            $tier,
            $weights,
            $bias,
            $samplesUsed,
            $finalError,
            $epochsRun,
            $now,
            $timestamp
        ): void {
            if ($tier === null) {
                ModelWeight::query()->upsert(
                    [[
                        'city' => $city,
                        'w_budget' => $weights['budget'],
                        'w_wifi' => $weights['wifi'],
                        'w_ac' => $weights['ac'],
                        'w_bathroom' => $weights['bathroom'],
                        'w_kitchen' => $weights['kitchen'],
                        'w_parking' => $weights['parking'],
                        'bias' => $bias,
                        'training_samples' => $samplesUsed,
                        'final_error' => $finalError,
                        'last_trained' => $timestamp,
                    ]],
                    ['city'],
                    [
                        'w_budget',
                        'w_wifi',
                        'w_ac',
                        'w_bathroom',
                        'w_kitchen',
                        'w_parking',
                        'bias',
                        'training_samples',
                        'final_error',
                        'last_trained',
                    ],
                );
            } else {
                ModelWeightTiered::query()->upsert(
                    [[
                        'city' => $city,
                        'tier' => $tier,
                        'w_budget' => $weights['budget'],
                        'w_wifi' => $weights['wifi'],
                        'w_ac' => $weights['ac'],
                        'w_bathroom' => $weights['bathroom'],
                        'w_kitchen' => $weights['kitchen'],
                        'w_parking' => $weights['parking'],
                        'bias' => $bias,
                        'training_samples' => $samplesUsed,
                        'final_error' => $finalError,
                        'last_trained' => $timestamp,
                        'model_version' => self::MODEL_VERSION,
                    ]],
                    ['city', 'tier'],
                    [
                        'w_budget',
                        'w_wifi',
                        'w_ac',
                        'w_bathroom',
                        'w_kitchen',
                        'w_parking',
                        'bias',
                        'training_samples',
                        'final_error',
                        'last_trained',
                        'model_version',
                    ],
                );
            }

            ModelTrainingLog::query()->create([
                'city' => $city,
                'tier' => $tier,
                'samples_used' => $samplesUsed,
                'final_error' => $finalError,
                'iterations' => $epochsRun,
                'trained_at' => $now,
                'model_type' => $tier !== null ? 'TIERED' : 'LEGACY',
            ]);
        });
    }

    /**
     * Compute clamped MSE over all samples for given weights and bias.
     *
     * @param  list<array{x: array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}, y: float}>  $samples
     * @param  array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}  $weights
     */
    private function computeMse(array $samples, array $weights, float $bias): float
    {
        $count = count($samples);

        if ($count === 0) {
            return 0.0;
        }

        $sumSquaredError = 0.0;

        foreach ($samples as $sample) {
            $pred = max(0.0, min(1.0, $this->rawDotProduct($weights, $bias, $sample['x'])));
            $diff = $sample['y'] - $pred;
            $sumSquaredError += $diff * $diff;
        }

        return $sumSquaredError / $count;
    }

    /**
     * @param  array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}  $weights
     * @param  array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}  $encoded
     */
    private function rawDotProduct(array $weights, float $bias, array $encoded): float
    {
        return ($weights['budget'] * $encoded['budget'])
            + ($weights['wifi'] * $encoded['wifi'])
            + ($weights['ac'] * $encoded['ac'])
            + ($weights['bathroom'] * $encoded['bathroom'])
            + ($weights['kitchen'] * $encoded['kitchen'])
            + ($weights['parking'] * $encoded['parking'])
            + $bias;
    }

    /**
     * @return array{budget: float, wifi: float, ac: float, bathroom: float, kitchen: float, parking: float}
     */
    private function zeroWeights(): array
    {
        return [
            'budget' => 0.0,
            'wifi' => 0.0,
            'ac' => 0.0,
            'bathroom' => 0.0,
            'kitchen' => 0.0,
            'parking' => 0.0,
        ];
    }
}
