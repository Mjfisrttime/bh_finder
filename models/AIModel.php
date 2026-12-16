<?php
/**
 * ============================================================
 * LinearRegressionModel.php - SIMPLIFIED VERSION
 * ============================================================
 * Linear Regression with Gradient Descent
 * Now with tier support (optional, backward compatible)
 * 
 * Place in: includes/AIModel.php (REPLACE EXISTING)
 * ============================================================
 */

class LinearRegressionModel
{

    private PDO $pdo;
    private string $city;
    private ?string $tier;
    private array $weights = [];
    private float $bias = 0.0;
    private int $samples = 0;
    private float $learning_rate = 0.001;
    private int $iterations = 100;
    private float $last_final_error = 0.0;

    const MIN_SAMPLES_LEGACY = 20;
    const MIN_SAMPLES_TIER = 10;
    const MIN_SAMPLES = 20;
    const MAX_SAMPLES = 500;
    const PRICE_MIN = 500;
    const PRICE_MAX = 10000;
    const L2_LAMBDA = 0.001;
    const WEIGHT_CLIP = 10.0;
    const BINARY_SCALE = 0.5;

    /**
     * Constructor
     * @param PDO $pdo
     * @param string $city
     * @param string|null $tier 'LOW', 'MID', 'HIGH', or null for legacy
     */
    public function __construct(PDO $pdo, string $city, ?string $tier = null)
    {
        $this->pdo = $pdo;
        $this->city = trim($city);
        $this->tier = $tier;

        $this->weights = [
            'budget' => 0.0,
            'wifi' => 0.0,
            'ac' => 0.0,
            'bathroom' => 0.0,
            'kitchen' => 0.0,
            'parking' => 0.0
        ];

        $this->loadModel();
    }

    /**
     * Load existing model weights from database
     */
    public function loadModel(): bool
    {
        try {
            if ($this->tier !== null) {
                // Load tier-specific model
                $sql = "SELECT * FROM model_weights_tiered WHERE city = ? AND tier = ?";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([$this->city, $this->tier]);
            } else {
                // Load legacy model
                $sql = "SELECT * FROM model_weights WHERE city = ?";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([$this->city]);
            }

            $row = $stmt->fetch(PDO::FETCH_ASSOC);

            if ($row) {
                $this->weights = [
                    'budget' => (float) $row['w_budget'],
                    'wifi' => (float) $row['w_wifi'],
                    'ac' => (float) $row['w_ac'],
                    'bathroom' => (float) $row['w_bathroom'],
                    'kitchen' => (float) $row['w_kitchen'],
                    'parking' => (float) $row['w_parking']
                ];
                $this->bias = (float) $row['bias'];
                $this->samples = (int) $row['training_samples'];
                $this->last_final_error = (float) ($row['final_error'] ?? 0.0);

                $label = $this->tier ? "{$this->city}/{$this->tier}" : $this->city;
                error_log("[AI] Loaded model: $label (samples: {$this->samples})");
                return true;
            }

            return false;

        } catch (Exception $e) {
            error_log("[AI] loadModel error: " . $e->getMessage());
            return false;
        }
    }

    /**
     * Predict price
     */
    public function predictPrice(array $features): ?int
    {
        if (
            $this->samples < self::MIN_SAMPLES &&
            $this->bias == 0 &&
            array_sum($this->weights) == 0
        ) {
            return null;
        }

        $norm_budget = log1p((float) ($features['budget'] ?? 5000)) / log1p(self::PRICE_MAX);
        $wifi = (float) (($features['wifi'] ?? 0) * self::BINARY_SCALE);
        $ac = (float) (($features['ac'] ?? 0) * self::BINARY_SCALE);
        $bathroom = (float) (($features['bathroom'] ?? 0) * self::BINARY_SCALE);
        $kitchen = (float) (($features['kitchen'] ?? 0) * self::BINARY_SCALE);
        $parking = (float) (($features['parking'] ?? 0) * self::BINARY_SCALE);

        $prediction =
            ($this->weights['budget'] * $norm_budget) +
            ($this->weights['wifi'] * $wifi) +
            ($this->weights['ac'] * $ac) +
            ($this->weights['bathroom'] * $bathroom) +
            ($this->weights['kitchen'] * $kitchen) +
            ($this->weights['parking'] * $parking) +
            $this->bias;

        $prediction = max(0.0, min(1.0, $prediction));
        $price = self::PRICE_MIN +
            ($prediction * (self::PRICE_MAX - self::PRICE_MIN));

        return (int) round(
            max(self::PRICE_MIN, min(self::PRICE_MAX, $price))
        );
    }

    /**
     * Train model using gradient descent
     */
    public function trainModel(float $learning_rate = 0.0001, int $iterations = 1000): array
    {
        try {
            $this->learning_rate = $learning_rate;
            $this->iterations = $iterations;

            $training_data = $this->getTrainingData();
            $nSamples = count($training_data);

            $minRequired = ($this->tier === null)
                ? self::MIN_SAMPLES_LEGACY
                : self::MIN_SAMPLES_TIER;

            if ($nSamples < $minRequired) {
                return [
                    'success' => false,
                    'error' => 'Insufficient training samples',
                    'samples_available' => $nSamples,
                    'samples_needed' => $minRequired,
                    'city' => $this->city,
                    'tier' => $this->tier
                ];
            }

            $label = $this->tier ? "{$this->city}/{$this->tier}" : $this->city;
            error_log("[AI] Training $label with $nSamples samples");

            $mse_history = [];
            $best_mse = INF;
            $patience = 10;
            $no_improve = 0;

            for ($iter = 0; $iter < $this->iterations; $iter++) {
                $total_error = 0.0;
                $count = 0;

                shuffle($training_data);

                foreach ($training_data as $sample) {
                    $norm_budget = log1p((float) ($sample['budget'] ?? 5000)) / log1p(self::PRICE_MAX);
                    $wifi = ((int) $sample['wifi']) ? self::BINARY_SCALE : 0.0;
                    $ac = ((int) $sample['ac']) ? self::BINARY_SCALE : 0.0;
                    $bathroom = ((int) $sample['bathroom']) ? self::BINARY_SCALE : 0.0;
                    $kitchen = ((int) $sample['kitchen']) ? self::BINARY_SCALE : 0.0;
                    $parking = ((int) $sample['parking']) ? self::BINARY_SCALE : 0.0;

                    $prediction =
                        ($this->weights['budget'] * $norm_budget) +
                        ($this->weights['wifi'] * $wifi) +
                        ($this->weights['ac'] * $ac) +
                        ($this->weights['bathroom'] * $bathroom) +
                        ($this->weights['kitchen'] * $kitchen) +
                        ($this->weights['parking'] * $parking) +
                        $this->bias;

                    $prediction = max(0.0, min(1.0, $prediction));

                    $actual = ($sample['final_price'] - self::PRICE_MIN)
                        / (self::PRICE_MAX - self::PRICE_MIN);
                    $error = $actual - $prediction;
                    $total_error += ($error * $error);
                    $count++;

                    $this->weights['budget'] += $this->learning_rate * ($error * $norm_budget - self::L2_LAMBDA * $this->weights['budget']);
                    $this->weights['wifi'] += $this->learning_rate * ($error * $wifi - self::L2_LAMBDA * $this->weights['wifi']);
                    $this->weights['ac'] += $this->learning_rate * ($error * $ac - self::L2_LAMBDA * $this->weights['ac']);
                    $this->weights['bathroom'] += $this->learning_rate * ($error * $bathroom - self::L2_LAMBDA * $this->weights['bathroom']);
                    $this->weights['kitchen'] += $this->learning_rate * ($error * $kitchen - self::L2_LAMBDA * $this->weights['kitchen']);
                    $this->weights['parking'] += $this->learning_rate * ($error * $parking - self::L2_LAMBDA * $this->weights['parking']);
                    $this->bias += $this->learning_rate * $error;

                    foreach ($this->weights as $k => &$w) {
                        $w = max(-self::WEIGHT_CLIP, min(self::WEIGHT_CLIP, $w));
                    }
                    unset($w);
                    $this->bias = max(-self::WEIGHT_CLIP, min(self::WEIGHT_CLIP, $this->bias));
                }

                $mse = ($count > 0) ? ($total_error / $count) : 0.0;
                $mse_history[] = $mse;

                if ($mse < $best_mse - 1e-6) {
                    $best_mse = $mse;
                    $no_improve = 0;
                } else {
                    $no_improve++;
                    if ($no_improve >= $patience) {
                        break;
                    }
                }
            }

            $final_mse = (!empty($mse_history)) ? end($mse_history) : 0.0;
            $this->last_final_error = $final_mse;
            $this->samples = $nSamples;

            error_log("[AI] Training done - MSE: " . round($final_mse, 2));

            // SAVE TO DATABASE
            $saved = $this->saveModel($final_mse);

            if ($saved) {
                $this->logTrainingRun(
                    $this->city,
                    $this->tier,
                    $nSamples,
                    $this->iterations,
                    $final_mse
                );
            }

            return [
                'success' => $saved,
                'city' => $this->city,
                'tier' => $this->tier,
                'final_error' => round($final_mse, 2),
                'iterations' => $this->iterations,
                'samples_used' => $nSamples,
                'message' => $saved ? 'Model trained and saved successfully' : 'Training completed but save failed'
            ];

        } catch (Exception $e) {
            error_log("[AI] trainModel error: " . $e->getMessage());
            return [
                'success' => false,
                'error' => $e->getMessage(),
                'city' => $this->city,
                'tier' => $this->tier
            ];
        }
    }

    /**
     * Get training data for this city/tier
     */
    private function getTrainingData(): array
    {
        try {
            if ($this->tier === null) {
                // legacy
                $sql = "SELECT budget, wifi, ac, bathroom, kitchen, parking, final_price
                        FROM training_data
                        WHERE city = ?
                        ORDER BY logged_at DESC
                        LIMIT " . self::MAX_SAMPLES;

                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([$this->city]);
            } else {
                // tier-specific
                $sql = "SELECT budget, wifi, ac, bathroom, kitchen, parking, final_price
                        FROM training_data
                        WHERE city = ?
                        AND tier = ?
                        ORDER BY logged_at DESC
                        LIMIT " . self::MAX_SAMPLES;

                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([$this->city, $this->tier]);
            }

            return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];

        } catch (Exception $e) {
            error_log("[AI] getTrainingData error: " . $e->getMessage());
            return [];
        }
    }

    private function logTrainingRun(
        string $city,
        ?string $tier,
        int $samples,
        int $iterations,
        float $final_error
    ): void {
        try {
            $stmt = $this->pdo->prepare(
                "INSERT INTO model_training_log 
            (city, tier, samples_used, final_error, iterations, trained_at, model_type)
            VALUES (?, ?, ?, ?, ?, NOW(), ?)"
            );

            // ✅ Set correct model_type
            $modelType = $tier ? 'TIERED' : 'LEGACY';

            $stmt->execute([
                $city,
                $tier,           // Will be NULL for LEGACY, or 'LOW'/'MID'/'HIGH' for TIERED
                $samples,
                round($final_error, 4),
                $iterations,
                $modelType       // ✅ AUTO-SET based on tier
            ]);
        } catch (Exception $e) {
            error_log("[AI] Training log error: " . $e->getMessage());
        }
    }
    /**
     * Save model to database - SIMPLE & WORKING VERSION
     */
    private function saveModel(float $final_error): bool
    {
        try {
            if ($this->tier !== null) {
                // Tier model: DELETE old + INSERT new
                $this->pdo->prepare("DELETE FROM model_weights_tiered WHERE city = ? AND tier = ?")->execute([$this->city, $this->tier]);

                $sql = "INSERT INTO model_weights_tiered
                    (city, tier, w_budget, w_wifi, w_ac, w_bathroom, w_kitchen, w_parking, bias, training_samples, final_error, last_trained)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
                    ON DUPLICATE KEY UPDATE
                        w_budget = VALUES(w_budget),
                        w_wifi = VALUES(w_wifi),
                        w_ac = VALUES(w_ac),
                        w_bathroom = VALUES(w_bathroom),
                        w_kitchen = VALUES(w_kitchen),
                        w_parking = VALUES(w_parking),
                        bias = VALUES(bias),
                        training_samples = VALUES(training_samples),
                        final_error = VALUES(final_error),
                        last_trained = NOW()";
                $stmt = $this->pdo->prepare($sql);
                return $stmt->execute([
                    $this->city,
                    $this->tier,
                    (float) $this->weights['budget'],
                    (float) $this->weights['wifi'],
                    (float) $this->weights['ac'],
                    (float) $this->weights['bathroom'],
                    (float) $this->weights['kitchen'],
                    (float) $this->weights['parking'],
                    (float) $this->bias,
                    $this->samples,
                    round($final_error, 2)
                ]);
            } else {
                // Legacy: UPDATE only
                $sql = "UPDATE model_weights
                       SET w_budget = ?, w_wifi = ?, w_ac = ?, w_bathroom = ?, w_kitchen = ?, w_parking = ?, 
                           bias = ?, training_samples = ?, final_error = ?, last_trained = NOW()
                       WHERE city = ?";

                $stmt = $this->pdo->prepare($sql);
                return $stmt->execute([
                    (float) $this->weights['budget'],
                    (float) $this->weights['wifi'],
                    (float) $this->weights['ac'],
                    (float) $this->weights['bathroom'],
                    (float) $this->weights['kitchen'],
                    (float) $this->weights['parking'],
                    (float) $this->bias,
                    $this->samples,
                    round($final_error, 2),
                    $this->city
                ]);
            }

        } catch (Exception $e) {
            error_log("[AI] saveModel error: " . $e->getMessage());
            return false;
        }
    }

    /**
     * Get model status
     */
    public function getModelStatus(): array
    {
        $minRequired = ($this->tier === null)
            ? self::MIN_SAMPLES_LEGACY
            : self::MIN_SAMPLES_TIER;

        return [
            'city' => $this->city,
            'tier' => $this->tier,
            'training_samples' => $this->samples,
            'weights' => $this->weights,
            'bias' => $this->bias,
            'final_error' => $this->last_final_error,
            'can_predict' => $this->samples >= $minRequired,
            'min_samples' => $minRequired
        ];
    }

}

?>