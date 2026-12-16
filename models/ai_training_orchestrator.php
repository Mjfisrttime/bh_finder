    <?php
    /**
     * ==========================================================
     * BH FINDER - AI Training Orchestrator
     * ==========================================================
     * Manages automatic model training triggers
     * Called automatically when training data is logged
     * ----------------------------------------------------------
     * Author: Mistiso Judyawon
     * Version: 1.0
     * ==========================================================
     */

    class AITrainingOrchestrator {
        
        private $pdo;
        private $city;
        
        // Training trigger thresholds
        const NEW_SAMPLES_THRESHOLD = 10;      // Retrain after 10 new samples
        const MIN_HOURS_BETWEEN_TRAINING = 1;  // Don't train more than once per hour
        const MIN_TOTAL_SAMPLES = 10;          // Minimum samples to even attempt training
        
        /**
         * Initialize orchestrator for a city
         * 
         * @param PDO $pdo Database connection
         * @param string $city City name
         */
        public function __construct(PDO $pdo, string $city) {
            $this->pdo = $pdo;
            $this->city = trim($city);
        }
        
        /**
         * Check if training should be triggered
         * Evaluates: new samples count + time since last training
         * 
         * @return array ['should_train' => bool, 'reason' => string, 'new_samples' => int]
         */
        public function shouldTrain(): array {
            try {
                // Get current model status
                $sql = "SELECT training_samples, last_trained FROM model_weights WHERE city = :city";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);
                $model = $stmt->fetch(PDO::FETCH_ASSOC);
                
                if (!$model) {
                    // Auto-create model entry
                    require_once __DIR__ . '/AIModel.php';
                    $ai = new LinearRegressionModel($this->pdo, $this->city); 

                    // Reload it
                    $sql = "SELECT training_samples, last_trained FROM model_weights WHERE city = :city";
                    $stmt = $this->pdo->prepare($sql);
                    $stmt->execute([':city' => $this->city]);
                    $model = $stmt->fetch(PDO::FETCH_ASSOC);
                }

                
                // Get total samples in training_data
                // --------------------------------------------------
// Get total samples in training_data
// --------------------------------------------------
                $sql = "SELECT COUNT(*) as total FROM training_data WHERE city = :city";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);

                $countRow = $stmt->fetch(PDO::FETCH_ASSOC);

                if ($countRow === false || !isset($countRow['total'])) {
                    return [
                        'should_train' => false,
                        'reason' => 'No training data found for city',
                        'new_samples' => 0
                    ];
                }

                $total_samples = (int)$countRow['total'];

                // --------------------------------------------------
                // SAFELY calculate new samples
                // --------------------------------------------------
                $trained_samples = (int)($model['training_samples'] ?? 0);
                $new_samples = max(0, $total_samples - $trained_samples);
                /*$sql = "SELECT COUNT(*) as total FROM training_data WHERE city = :city";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);
                $model = $stmt->fetch(PDO::FETCH_ASSOC);

                if ($model === false) {
                    $model = [
                        'training_samples' => 0,
                        'last_trained' => null
                    ];
                }

                if ($result === false || !isset($result['total'])) {
                    return [
                        'should_train' => false,
                        'reason' => 'No training data found for city',
                        'new_samples' => 0
                    ];
                }
                $total_samples = (int)$result['total'];
                                
                // Calculate new samples
                $trained_samples = (int)($model['training_samples'] ?? 0);
                $new_samples = max(0, $total_samples - $trained_samples);
                */

                // Check minimum total samples
                if ($total_samples < self::MIN_TOTAL_SAMPLES) {
                    return [
                        'should_train' => false,
                        'reason' => "Insufficient total samples ({$total_samples}/" . self::MIN_TOTAL_SAMPLES . ")",
                        'new_samples' => $new_samples
                    ];
                }
                
                // If never trained before, allow training immediately
                if (empty($model['last_trained'])) {
                    return [
                        'should_train' => true,
                        'reason' => 'First time training (last_trained is NULL)',
                        'new_samples' => $new_samples,
                        'total_samples' => $total_samples
                    ];
                }

                $last_trained = new DateTime($model['last_trained']);
                $now = new DateTime();
                $interval = $now->diff($last_trained);
                $hours_ago = ($interval->days * 24) + $interval->h + ($interval->i / 60);


                
                if ($hours_ago < self::MIN_HOURS_BETWEEN_TRAINING) {
                    return [
                        'should_train' => false,
                        'reason' => "Recently trained ({$hours_ago}h ago, need " . self::MIN_HOURS_BETWEEN_TRAINING . "h)",
                        'new_samples' => $new_samples
                    ];
                }
                
                // All conditions met - training should proceed
                return [
                    'should_train' => true,
                    'reason' => "Ready to train ({$new_samples} new samples, {$hours_ago}h since last training)",
                    'new_samples' => $new_samples,
                    'total_samples' => $total_samples
                ];
                
            } catch (Exception $e) {
                error_log("[Orchestrator] shouldTrain error for {$this->city}: " . $e->getMessage());
                return [
                    'should_train' => false,
                    'reason' => 'Error checking training eligibility',
                    'error' => $e->getMessage()
                ];
            }
        }
        
        /**
         * Execute training for this city
         * Trains the model and logs the result
         * 
         * @return array Training result
         */
        public function executeTrain(): array {
            try {
                // Import AIModel
                if (!file_exists(__DIR__ . '/AIModel.php')) {
                    error_log("[Orchestrator] AIModel.php not found");
                    return ['success' => false, 'error' => 'AIModel.php missing'];
                }
                
                require_once __DIR__ . '/AIModel.php';
                
                error_log("[Orchestrator] Starting training for city: {$this->city}");
                
                // Initialize AI model
                $ai = new LinearRegressionModel($this->pdo, $this->city);
                
                // Train model
                $result = $ai->trainModel(0.00001, 200);
                
                if ($result['success']) {
                    error_log("[Orchestrator] Training successful for {$this->city}: " . json_encode($result));
                    return [
                        'success' => true,
                        'city' => $this->city,
                        'message' => 'Model trained successfully',
                        'details' => $result
                    ];
                } else {
                    error_log("[Orchestrator] Training failed for {$this->city}: " . json_encode($result));
                    return [
                        'success' => false,
                        'city' => $this->city,
                        'message' => $result['message'] ?? 'Training failed',
                        'error' => $result['error'] ?? 'Unknown error'
                    ];
                }
                
            } catch (Exception $e) {
                error_log("[Orchestrator] executeTrain error for {$this->city}: " . $e->getMessage());
                return [
                    'success' => false,
                    'error' => $e->getMessage()
                ];
            }
        }
        
        /**
         * Get training status for dashboard display
         * 
         * @return array Status information
         */
        public function getTrainingStatus(): array {
            try {
                // Check if should train
                $should_train = $this->shouldTrain();
                
                // Get current model info
                $sql = "
                    SELECT training_samples, last_trained, 
                        ROUND(w_budget, 4) as w_budget,
                        ROUND(w_wifi, 4) as w_wifi,
                        ROUND(w_ac, 4) as w_ac,
                        ROUND(w_bathroom, 4) as w_bathroom,
                        ROUND(w_kitchen, 4) as w_kitchen,
                        ROUND(w_parking, 4) as w_parking,
                        ROUND(bias, 4) as bias
                    FROM model_weights 
                    WHERE city = :city
                ";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);
                $model = $stmt->fetch(PDO::FETCH_ASSOC);
                
                // Get total training samples
                $sql = "SELECT COUNT(*) as total FROM training_data WHERE city = :city";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);
                $result = $stmt->fetch(PDO::FETCH_ASSOC);
                $total = (int)$result['total'];
                
                // Get recent trainings
                $sql = "
                    SELECT trained_at, samples_used, ROUND(final_error, 2) as final_error, iterations
                    FROM model_training_log
                    WHERE city = :city
                    ORDER BY trained_at DESC
                    LIMIT 5
                ";
                $stmt = $this->pdo->prepare($sql);
                $stmt->execute([':city' => $this->city]);
                $history = $stmt->fetchAll(PDO::FETCH_ASSOC);
                
                return [
                    'city' => $this->city,
                    'total_samples' => $total,
                    'trained_samples' => (int)($model['training_samples'] ?? 0),
                    'model' => $model,
                    'should_train' => $should_train,
                    'training_history' => $history,
                    'status_text' => $should_train['should_train'] 
                        ? '✅ Ready to train' 
                        : '⏳ ' . $should_train['reason']
                ];
                
            } catch (Exception $e) {
                error_log("[Orchestrator] getTrainingStatus error: " . $e->getMessage());
                return [
                    'city' => $this->city,
                    'error' => $e->getMessage()
                ];
            }
        }
    }

    /**
     * Helper: Auto-train if conditions are met
     * Called automatically from search_logger.php
     * 
     * @param string $city City to potentially train
     * @param PDO $pdo Database connection
     * @return array Training result or status check result
     */
    function autoTrainIfNeeded(string $city, PDO $pdo): array {
        try {
            $orchestrator = new AITrainingOrchestrator($pdo, $city);
            
            // Check if training should happen
            $check = $orchestrator->shouldTrain();
            
            if ($check['should_train']) {
                error_log("[Auto-Train] Conditions met for {$city} - executing training");
                return $orchestrator->executeTrain();
            } else {
                error_log("[Auto-Train] Training not triggered for {$city}: " . $check['reason']);
                return [
                    'trained' => false,
                    'reason' => $check['reason'],
                    'new_samples' => $check['new_samples']
                ];
            }
            
        } catch (Exception $e) {
            error_log("[Auto-Train] Error: " . $e->getMessage());
            return [
                'success' => false,
                'error' => $e->getMessage()
            ];
        }
    }

    ?>