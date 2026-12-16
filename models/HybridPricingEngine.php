<?php
/**
 * ============================================================
 * HybridPricingEngine.php - FINAL FIXED VERSION
 * ============================================================
 * Orchestrates the hybrid ML system:
 * 1. Classify room by tier
 * 2. Load tier-specific regression model
 * 3. Predict price
 * 
 * Place in: includes/HybridPricingEngine.php
 * ============================================================
 */

class HybridPricingEngine {
    private PDO $pdo;
    private RoomTierClassifier $classifier;
    private LinearRegressionModel $regressor;
    
    public function __construct(PDO $pdo) {
        $this->pdo = $pdo;
        
        if (!file_exists(__DIR__ . '/RoomTierClassifier.php')) {
            throw new Exception("RoomTierClassifier.php not found");
        }
        require_once __DIR__ . '/RoomTierClassifier.php';
        $this->classifier = new RoomTierClassifier($pdo);
        
        if (!file_exists(__DIR__ . '/AIModel.php')) {
            throw new Exception("AIModel.php not found");
        }
        require_once __DIR__ . '/AIModel.php';
    }
    
    /**
     * Main method: Predict price for a room using hybrid model
     */
    public function predictPrice(int $room_id): array {
        try {
            $stmt = $this->pdo->prepare(
                "SELECT r.id, r.price, bh.city FROM rooms r
                 JOIN boarding_houses bh ON r.bh_id = bh.id
                 WHERE r.id = ?"
            );
            $stmt->execute([$room_id]);
            $room = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$room) {
                return $this->errorResponse("Room not found", 'unknown');
            }
            
            $city = $room['city'];
            
            $classification = $this->classifier->getClassification($room_id);
            $tier = $classification['tier'];
            $quality_score = $classification['score'];
            $amenity_count = $classification['amenity_count'];
            
            $modelExists = $this->tierModelExists($city, $tier);
            
            if (!$modelExists) {
                return $this->fallbackToSingleModel($room_id, $city, $tier, $quality_score, $amenity_count);
            }
            
            $this->regressor = new LinearRegressionModel($this->pdo, $city, $tier);
            $features = $this->getRoomFeatures($room_id);
            $predicted_price = $this->regressor->predictPrice($features);
            
            if ($predicted_price === null) {
                return $this->fallbackToSingleModel($room_id, $city, $tier, $quality_score, $amenity_count);
            }
            
            $modelStatus = $this->regressor->getModelStatus();
            $training_samples = $modelStatus['training_samples'] ?? 0;
            $confidence = $this->calculateConfidence($training_samples, $tier);
            
            return [
                'predicted_price' => $predicted_price,
                'tier' => $tier,
                'quality_score' => $quality_score,
                'amenity_count' => $amenity_count,
                'confidence' => $confidence,
                'training_samples' => $training_samples,
                'method' => 'hybrid',
                'success' => true
            ];
            
        } catch (Exception $e) {
            return $this->errorResponse($e->getMessage(), 'unknown');
        }
    }
    
    /**
     * Check if tier-specific model is trained
     */
    private function tierModelExists(string $city, string $tier): bool {
        try {
            $stmt = $this->pdo->prepare(
                "SELECT training_samples FROM model_weights_tiered 
                 WHERE city = ? AND tier = ? AND training_samples > 0"
            );
            $stmt->execute([$city, $tier]);
            $result = $stmt->fetch(PDO::FETCH_ASSOC);
            
            return $result !== false && (int)$result['training_samples'] >= 10;
            
        } catch (Exception $e) {
            return false;
        }
    }
    
    /**
     * Fallback to single model - FIXED (removed AND tier IS NULL)
     */
    private function fallbackToSingleModel(int $room_id, string $city, string $tier, float $quality_score, int $amenity_count): array {
        try {
            $stmt = $this->pdo->prepare(
                "SELECT training_samples FROM model_weights WHERE city = ?"
            );
            $stmt->execute([$city]);
            $oldModel = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$oldModel || (int)$oldModel['training_samples'] < 10) {
                return $this->errorResponse("No model available for $city", $tier);
            }
            
            $this->regressor = new LinearRegressionModel($this->pdo, $city);
            $features = $this->getRoomFeatures($room_id);
            $predicted_price = $this->regressor->predictPrice($features);
            
            if ($predicted_price === null) {
                return $this->errorResponse("Prediction failed", $tier);
            }
            
            $confidence = min(70, round(((int)$oldModel['training_samples'] / 100) * 100));
            
            return [
                'predicted_price' => $predicted_price,
                'tier' => $tier,
                'quality_score' => $quality_score,
                'amenity_count' => $amenity_count,
                'confidence' => $confidence,
                'training_samples' => (int)$oldModel['training_samples'],
                'method' => 'fallback_legacy',
                'success' => true
            ];
            
        } catch (Exception $e) {
            return $this->errorResponse("Fallback failed: " . $e->getMessage(), $tier);
        }
    }
    
    /**
     * Get default features
     */
    private function getDefaultFeatures(): array {
        return [
            'budget' => 5000,
            'wifi' => 1,
            'ac' => 1,
            'bathroom' => 1,
            'kitchen' => 0,
            'parking' => 0
        ];
}

    private function getRoomFeatures(int $room_id): array {
        $stmt = $this->pdo->prepare(
            "SELECT 
                price AS budget,
                has_wifi AS wifi,
                has_ac AS ac,
                has_bathroom AS bathroom,
                has_kitchen AS kitchen,
                has_parking AS parking
            FROM rooms
            WHERE id = ?"
        );
        $stmt->execute([$room_id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        return [
            'budget' => (int)($row['budget'] ?? 5000),
            'wifi' => (int)($row['wifi'] ?? 0),
            'ac' => (int)($row['ac'] ?? 0),
            'bathroom' => (int)($row['bathroom'] ?? 0),
            'kitchen' => (int)($row['kitchen'] ?? 0),
            'parking' => (int)($row['parking'] ?? 0)
        ];
    }
    /**
     * Calculate confidence
     */
        private function calculateConfidence(int $training_samples, string $tier, int $amenity_count = 0): float {
            // Base tier factor
            $tier_factor = [
                'LOW' => 1.0,
                'MID' => 0.9,
                'HIGH' => 0.8
            ];
            $factor = $tier_factor[$tier] ?? 1.0;

            // Training sample contribution (max 100)
            $sample_conf = min(100, ($training_samples / 50) * 100);

            // Amenity adjustment: more amenities = higher confidence (max +20%)
            $amenity_bonus = min(20, $amenity_count * 4);

            $confidence = round($sample_conf * $factor + $amenity_bonus);
            return max(10, min(100, $confidence));
        }

    
    /**
     * Error response
     */
    private function errorResponse(string $error_msg, string $tier): array {
        return [
            'predicted_price' => null,
            'tier' => $tier,
            'confidence' => 0,
            'method' => 'error',
            'error' => $error_msg,
            'success' => false
        ];
    }
    
    /**
     * Get tier breakdown for dashboard
     */
    public function getTierBreakdown(string $city): array {
        try {
            return $this->classifier->getTierStats($city);
        } catch (Exception $e) {
            return ['total' => 0, 'by_tier' => []];
        }
    }
    /**
 * Real-time price preview for form (BEFORE room is saved)
 * NOW RESPONDS TO AMENITY CHANGES! 🎯
 */
public function predictPreview(
    int $bh_id,
    string $tier,
    array $amenities,
    int $capacity
): array {
    try {
        // Get city from boarding house
        $stmt = $this->pdo->prepare("SELECT city FROM boarding_houses WHERE id = ?");
        $stmt->execute([$bh_id]);
        $bh = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$bh) {
            return [
                'success' => false,
                'error' => 'Boarding house not found',
                'price' => 3000,
                'confidence' => 0,
                'mode' => 'error'
            ];
        }
        

        $city = $bh['city'];
        
        // Calculate amenity count for adjustment
        $amenityCount = array_sum(array_values($amenities));

        // 1️⃣ Try tier-specific ML model first
        $tierModel = $this->getModelStatus($city, $tier);
        
        if ($tierModel['trained'] && $tierModel['training_samples'] >= 10) {
            // Use tier-specific ML model with actual amenities
            $features = [
                'budget' => 5000, // Placeholder for preview
                'wifi' => $amenities['has_wifi'] ?? 0,
                'ac' => $amenities['has_ac'] ?? 0,
                'bathroom' => $amenities['has_bathroom'] ?? 0,
                'kitchen' => $amenities['has_kitchen'] ?? 0,
                'parking' => $amenities['has_parking'] ?? 0
            ];
            
            $this->regressor = new LinearRegressionModel($this->pdo, $city, $tier);
            $predicted_price = $this->regressor->predictPrice($features);
            
            if ($predicted_price !== null) {
                $confidence = $this->calculateConfidence($tierModel['training_samples'], $tier, $amenityCount);
                
                return [
                    'success' => true,
                    'price' => (int)round($predicted_price),
                    'confidence' => (int)$confidence,
                    'mode' => 'ml',
                    'tier' => $tier,
                    'samples' => $tierModel['training_samples']
                ];
            }
        }
        
        // 2️⃣ Fallback: Tier-based market average WITH amenity adjustment
        $avgQuery = "
            SELECT AVG(r.price) AS avg_price, COUNT(*) AS count
            FROM rooms r
            JOIN boarding_houses bh ON r.bh_id = bh.id
            JOIN room_tier_classifications rtc ON r.id = rtc.room_id
            WHERE bh.city = ? AND rtc.assigned_tier = ?
        ";
        
        $stmt = $this->pdo->prepare($avgQuery);
        $stmt->execute([$city, $tier]);
        $tierAvg = $stmt->fetch(PDO::FETCH_ASSOC);
        
        if ($tierAvg && (int)$tierAvg['count'] >= 3) {
            // Good tier average available
            $basePrice = (float)$tierAvg['avg_price'];
            
            // 🎯 AMENITY ADJUSTMENT: ±8% per amenity from average
            // If this room has 5 amenities and tier avg has 2.5, price goes up
            // Get average amenity count for this tier
            $stmt = $this->pdo->prepare("
                SELECT AVG(amenity_count) AS avg_amenities
                FROM room_tier_classifications
                WHERE city = ? AND assigned_tier = ?
            ");
            $stmt->execute([$city, $tier]);
            $avgAmenityCount = (float)($stmt->fetchColumn() ?: 2.5);
            
            // Calculate adjustment multiplier
            $amenityDiff = $amenityCount - $avgAmenityCount;
            $adjustment = 1.0 + ($amenityDiff * 0.08); // 8% per amenity difference
            $adjustedPrice = $basePrice * $adjustment;
            $confidence = $this->calculateConfidence(
                (int)$tierAvg['count'],
                $tier,
                $amenityCount
            );

            
            return [
                'success' => true,
                'price' => (int)round($adjustedPrice),
                'confidence' => (int)$confidence,
                'mode' => 'tier_avg',
                'tier' => $tier,
                'samples' => (int)$tierAvg['count']
            ];
        }
        
        // 3️⃣ Last resort: Overall city average WITH tier multiplier AND amenity adjustment
        $stmt = $this->pdo->prepare("
            SELECT 
                AVG(price) AS avg_price, 
                COUNT(*) AS count,
                AVG(has_wifi + has_ac + has_bathroom + has_kitchen + has_parking) AS avg_amenities
            FROM rooms r
            JOIN boarding_houses bh ON r.bh_id = bh.id
            WHERE bh.city = ?
        ");
        $stmt->execute([$city]);
        $cityAvg = $stmt->fetch(PDO::FETCH_ASSOC);
        
        $basePrice = (float)($cityAvg['avg_price'] ?? 3000);
        $cityAvgAmenities = (float)($cityAvg['avg_amenities'] ?? 2.5);
        
        // Apply tier multiplier
        $tierMultipliers = ['LOW' => 0.75, 'MID' => 1.0, 'HIGH' => 1.35];
        $multiplier = $tierMultipliers[$tier] ?? 1.0;
        $tierAdjustedPrice = $basePrice * $multiplier;
        
        // Apply amenity adjustment
        $amenityDiff = $amenityCount - $cityAvgAmenities;
        $amenityAdjustment = 1.0 + ($amenityDiff * 0.08);
        $finalPrice = $tierAdjustedPrice * $amenityAdjustment;
        $confidence = $this->calculateConfidence(
            (int)($cityAvg['count'] ?? 0),
            $tier,
            $amenityCount
        );
        
        return [
            'success' => true,
            'price' => (int)round($finalPrice),
            'confidence' => (int)$confidence,
            'mode' => 'city_avg',
            'tier' => $tier,
            'samples' => (int)($cityAvg['count'] ?? 0)
        ];
        
    } catch (Exception $e) {
        return [
            'success' => false,
            'error' => $e->getMessage(),
            'price' => 3000,
            'confidence' => 0,
            'mode' => 'error'
        ];
    }
}
    /**
     * Get model status
     */
    public function getModelStatus(string $city, string $tier): array {
        try {
            $stmt = $this->pdo->prepare(
                "SELECT w_budget, w_wifi, w_ac, w_bathroom, w_kitchen, w_parking, bias, 
                        training_samples, final_error, last_trained
                 FROM model_weights_tiered
                 WHERE city = ? AND tier = ?"
            );
            $stmt->execute([$city, $tier]);
            $model = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$model) {
                return ['trained' => false, 'city' => $city, 'tier' => $tier];
            }
            
            return [
                'trained' => true,
                'city' => $city,
                'tier' => $tier,
                'training_samples' => (int)$model['training_samples'],
                'final_error' => (float)$model['final_error'],
                'last_trained' => $model['last_trained'],
                'weights' => [
                    'budget' => (float)$model['w_budget'],
                    'wifi' => (float)$model['w_wifi'],
                    'ac' => (float)$model['w_ac'],
                    'bathroom' => (float)$model['w_bathroom'],
                    'kitchen' => (float)$model['w_kitchen'],
                    'parking' => (float)$model['w_parking'],
                    'bias' => (float)$model['bias']
                ]
            ];
            
        } catch (Exception $e) {
            return ['trained' => false, 'error' => $e->getMessage()];
        }
    }
}

?>