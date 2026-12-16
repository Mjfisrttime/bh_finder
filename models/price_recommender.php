<?php
/**
 * ==========================================================
 * BH FINDER - Price Recommender Engine (Enhanced with AI)
 * ==========================================================
 * Recommends optimal prices for owner's rooms
 * Now uses Linear Regression (AIModel) instead of simple AVG
 * Based on actual room clicks (training_data) not just searches
 * 
 * UPDATED: Added hybrid model support (SAFE - all old functions kept)
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 2.1 (With Hybrid ML Support)
 * ==========================================================
 */

// Import AIModel for Linear Regression
if (!file_exists(__DIR__ . '/AIModel.php')) {
    error_log("[Price Recommender] AIModel.php not found!");
    die("Error: AIModel.php is missing from includes folder");
}
require_once __DIR__ . '/AIModel.php';

// Import hybrid engine if available
$hybrid_available = false;
if (file_exists(__DIR__ . '/HybridPricingEngine.php')) {
    require_once __DIR__ . '/HybridPricingEngine.php';
    require_once __DIR__ . '/RoomTierClassifier.php';
    $hybrid_available = true;
}

// Import analytics functions if not already loaded
if (!function_exists('getMarketStats')) {
    require_once __DIR__ . '/analytics_engine.php';
}

// ============================================================
// ORIGINAL FUNCTIONS (UNCHANGED - for backward compatibility)
// ============================================================

/**
 * Get recommended price for a room using AI Model
 * 
 * @param string $city - Room location
 * @param int $capacity - Room capacity (optional, for future use)
 * @param array $amenities - Room amenities ['wifi' => 1, 'ac' => 1, ...]
 * @param PDO $pdo - Database connection
 * @return array - ['recommended_price', 'min_price', 'max_price', 'confidence', 'data_points']
 */
function getRecommendedPrice($city, $capacity, $amenities, PDO $pdo)
{
    try {
        // Initialize AI Model for this city
        $tier = $amenities['tier'] ?? null; // optional, may be null
        $ai = new LinearRegressionModel($pdo, $city, $tier);

        // Get model status (how many training samples do we have?)
        $status = $ai->getModelStatus();

        // Step 1: Check if model has enough data to make predictions
        if (!$status['can_predict']) {
            // Fallback: Use search_logs average if AI model insufficient
            return getRecommendedPriceFallback($city, $amenities, $pdo, $status['training_samples']);
        }

        // Step 2: Prepare features for prediction
        $features = [
            'budget' => 5000,  // Default baseline budget for prediction
            'wifi' => (int) ($amenities['wifi'] ?? 0),
            'ac' => (int) ($amenities['ac'] ?? 0),
            'bathroom' => (int) ($amenities['bathroom'] ?? 0),
            'kitchen' => (int) ($amenities['kitchen'] ?? 0),
            'parking' => (int) ($amenities['parking'] ?? 0)
        ];

        // Step 3: Get AI prediction
        $predicted_price = $ai->predictPrice($features);

        if ($predicted_price === null) {
            return getRecommendedPriceFallback($city, $amenities, $pdo, $status['training_samples']);
        }

        // Step 4: Calculate confidence score
        // Square-root curve: honest scaling that rewards more data
        // 10->32%, 15->39%, 30->55%, 50->71%, 100->90%
        $samples = $status['training_samples'];
        $sampleConfidence = min(90, max(25, round(sqrt($samples / 100) * 100)));

        // Small boost (up to +5%) if model error is very low
        $modelError = $status['final_error'] ?? 1.0;
        $errorBoost = ($modelError < 0.05) ? 5 : (($modelError < 0.1) ? 3 : 0);

        $confidence = min(95, $sampleConfidence + $errorBoost);


        // Step 5: Calculate price range (±15% from prediction)
        $min_price = round($predicted_price * 0.85);
        $max_price = round($predicted_price * 1.15);

        error_log("[Price Recommender] AI Prediction for $city: ₱$predicted_price (confidence: $confidence%, samples: $samples)");

        return [
            'recommended_price' => (int) $predicted_price,
            'min_price' => (int) $min_price,
            'max_price' => (int) $max_price,
            'confidence' => $confidence,
            'data_points' => $samples,
            'city' => $city,
            'method' => $tier ? "AI Linear Regression ($tier Tier)" : 'AI Linear Regression (City)'
        ];

    } catch (Exception $e) {
        error_log("[Price Recommender] Error: " . $e->getMessage());
        return [
            'recommended_price' => 0,
            'min_price' => 0,
            'max_price' => 0,
            'confidence' => 0,
            'error' => 'Error calculating price: ' . $e->getMessage()
        ];
    }
}

/**
 * Fallback: Get recommended price using search_logs average
 * Used when AI model doesn't have enough training data yet
 * 
 * @param string $city - City name
 * @param array $amenities - Room amenities
 * @param PDO $pdo - Database connection
 * @param int $ai_samples - Number of AI training samples (for display)
 * @return array
 */
function getRecommendedPriceFallback($city, $amenities, PDO $pdo, $ai_samples = 0)
{
    try {
        $conditions = ["city = :city"];
        $params = [':city' => $city];

        // Add amenity filters from search preferences
        if (!empty($amenities['wifi'])) {
            $conditions[] = "wants_wifi = 1";
        }
        if (!empty($amenities['ac'])) {
            $conditions[] = "wants_ac = 1";
        }
        if (!empty($amenities['bathroom'])) {
            $conditions[] = "wants_bathroom = 1";
        }
        if (!empty($amenities['kitchen'])) {
            $conditions[] = "wants_kitchen = 1";
        }
        if (!empty($amenities['parking'])) {
            $conditions[] = "wants_parking = 1";
        }

        $whereClause = implode(" AND ", $conditions);

        // Query: Get average budget from search logs (last 365 days)
        $sql = "
            SELECT 
                ROUND(AVG(budget)) as avg_budget,
                COUNT(*) as data_points,
                MIN(budget) as min_budget,
                MAX(budget) as max_budget
            FROM search_logs
            WHERE $whereClause
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 365 DAY)
        ";

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $result = $stmt->fetch(PDO::FETCH_ASSOC);

        // Check if we have enough data
        if (!$result || $result['data_points'] < 5) {
            error_log("[Price Recommender] Fallback: Insufficient data (AI samples: $ai_samples)");
            return [
                'recommended_price' => 0,
                'min_price' => 0,
                'max_price' => 0,
                'confidence' => 0,
                'data_points' => $result['data_points'] ?? 0,
                'error' => 'Insufficient data - AI model needs ' . max(0, 20 - $ai_samples) . ' more samples',
                'method' => 'Awaiting AI training'
            ];
        }

        // Calculate prices
        $avg_budget = (int) $result['avg_budget'];
        $data_points = (int) $result['data_points'];

        $min_price = round($avg_budget * 0.9);
        $max_price = round($avg_budget * 1.1);
        $confidence = min(100, round(($data_points / 50) * 100));

        error_log("[Price Recommender] Using fallback (search logs avg) for $city: ₱$avg_budget");

        return [
            'recommended_price' => $avg_budget,
            'min_price' => (int) $min_price,
            'max_price' => (int) $max_price,
            'confidence' => $confidence,
            'data_points' => $data_points,
            'city' => $city,
            'method' => 'Search Logs Average (AI training in progress)'
        ];

    } catch (Exception $e) {
        error_log("[Price Recommender] Fallback error: " . $e->getMessage());
        return [
            'recommended_price' => 0,
            'min_price' => 0,
            'max_price' => 0,
            'confidence' => 0,
            'error' => 'An error occurred while calculating price recommendation.'
        ];
    }
}

/**
 * Get market analysis for a city
 * Shows trends, amenity demand, popular price ranges
 * 
 * @param string $city - City name
 * @param PDO $pdo - Database connection
 * @return array - Market data for dashboard display
 */
function getMarketAnalysis($city, PDO $pdo)
{
    try {
        // Get overall market stats
        $stats = getMarketStats($city, $pdo);

        // Get amenity demand
        $amenities = getAmenityDemandByCity($city, $pdo);

        // Get popular budget ranges
        $budgetRanges = getPopularBudgetRanges($city, $pdo, 5);

        // Get AI model status
        $ai = new LinearRegressionModel($pdo, $city, null); // explicitly city-level
        $aiStatus = $ai->getModelStatus();

        return [
            'city' => $city,
            'stats' => $stats,
            'amenities' => $amenities,
            'budget_ranges' => $budgetRanges,
            'ai_model' => $aiStatus
        ];

    } catch (Exception $e) {
        error_log("[Price Recommender] Error: " . $e->getMessage());
        return [];
    }
}

/**
 * Get price comparison with market
 * Shows if current price is too high, too low, or optimal
 * 
 * @param int $currentPrice - Current room price
 * @param int $recommendedPrice - Recommended price from AI
 * @return string - Status: 'optimal', 'high', 'low', 'unknown'
 */
function getPriceStatus($currentPrice, $recommendedPrice)
{
    if ($recommendedPrice === 0) {
        return 'unknown';
    }

    $difference = (($currentPrice - $recommendedPrice) / $recommendedPrice) * 100;

    if (abs($difference) <= 10) {
        return 'optimal';
    } elseif ($difference > 10) {
        return 'high';
    } else {
        return 'low';
    }
}

/**
 * Get price adjustment suggestion
 * Tells owner if they should increase, decrease, or keep price
 * 
 * @param int $currentPrice - Current price
 * @param int $recommendedPrice - AI Recommended price
 * @return array - ['suggestion', 'potential_gain']
 */
function getPriceAdjustmentSuggestion($currentPrice, $recommendedPrice)
{
    if ($recommendedPrice === 0) {
        return [
            'suggestion' => 'Not enough data to recommend - keep monitoring',
            'potential_gain' => 0
        ];
    }

    $difference = $recommendedPrice - $currentPrice;
    $percentDiff = round(($difference / $recommendedPrice) * 100, 1);

    if ($difference > 100) {
        return [
            'suggestion' => "🟢 Increase price by ₱" . number_format(abs($difference)) . " (+$percentDiff%) to match market demand",
            'potential_gain' => $difference
        ];
    } elseif ($difference < -100) {
        return [
            'suggestion' => "🟠 Consider lowering price by ₱" . number_format(abs($difference)) . " ($percentDiff%) to attract more seekers",
            'potential_gain' => $difference
        ];
    } else {
        return [
            'suggestion' => "🟢 Your price is perfectly aligned with AI market prediction!",
            'potential_gain' => 0
        ];
    }
}

// ============================================================
// NEW HYBRID FUNCTIONS (Added for Phase 2)
// ============================================================

/**
 * NEW: Get recommended price using HYBRID model (room-tier aware)
 * Only available if HybridPricingEngine is loaded
 * Falls back to legacy getRecommendedPrice if not available
 * 
 * @param int $room_id - Room ID (required for hybrid)
 * @param PDO $pdo - Database connection
 * @return array - ['recommended_price', 'tier', 'confidence', 'method']
 */
function getRecommendedPriceHybrid(int $room_id, PDO $pdo)
{
    global $hybrid_available;

    if (!$hybrid_available) {
        error_log("[Price Recommender] Hybrid not available, using legacy");
        // Get room details and call legacy function
        $stmt = $pdo->prepare("
            SELECT 
                r.has_wifi, r.has_ac, r.has_bathroom, r.has_kitchen, r.has_parking,
                bh.city,
                rtc.assigned_tier
            FROM rooms r
            JOIN boarding_houses bh ON r.bh_id = bh.id
            LEFT JOIN room_tier_classifications rtc ON r.id = rtc.room_id
            WHERE r.id = ?
        ");
        $stmt->execute([$room_id]);
        $room = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$room) {
            return ['error' => 'Room not found', 'success' => false];
        }

        $amenities = [
            'wifi' => $room['has_wifi'],
            'ac' => $room['has_ac'],
            'bathroom' => $room['has_bathroom'],
            'kitchen' => $room['has_kitchen'],
            'parking' => $room['has_parking'],
            'tier' => $room['assigned_tier'] ?? null
        ];

        return getRecommendedPrice($room['city'], 1, $amenities, $pdo);
    }

    try {
        $engine = new HybridPricingEngine($pdo);
        $result = $engine->predictPrice($room_id);

        if (!$result['success']) {
            error_log("[Price Recommender] Hybrid prediction failed: " . ($result['error'] ?? 'unknown'));
            return $result;
        }

        // Format result for consistency
        return [
            'recommended_price' => $result['predicted_price'],
            'min_price' => (int) ($result['predicted_price'] * 0.85),
            'max_price' => (int) ($result['predicted_price'] * 1.15),
            'tier' => $result['tier'],
            'quality_score' => $result['quality_score'],
            'amenity_count' => $result['amenity_count'],
            'confidence' => $result['confidence'],
            'training_samples' => $result['training_samples'] ?? 0,
            'method' => $result['method'],
            'success' => true
        ];

    } catch (Exception $e) {
        error_log("[Price Recommender] Hybrid error: " . $e->getMessage());
        return [
            'error' => $e->getMessage(),
            'success' => false
        ];
    }
}

/**
 * NEW: Get tier breakdown for owner dashboard
 * Shows how many rooms in each tier (LOW/MID/HIGH)
 * 
 * @param string $city - City name
 * @param PDO $pdo - Database connection
 * @return array - ['total' => int, 'by_tier' => ['LOW' => count, ...]]
 */
function getTierBreakdown(string $city, PDO $pdo)
{
    global $hybrid_available;

    if (!$hybrid_available) {
        return ['error' => 'Hybrid system not available'];
    }

    try {
        $classifier = new RoomTierClassifier($pdo);
        return $classifier->getTierStats($city);
    } catch (Exception $e) {
        error_log("[Price Recommender] Tier breakdown error: " . $e->getMessage());
        return ['error' => $e->getMessage()];
    }
}

/**
 * NEW: Classify all rooms in a city (for initial setup)
 * Should run once after deploying hybrid system
 * 
 * @param string $city - City name
 * @param PDO $pdo - Database connection
 * @return array - ['classified' => int, 'low' => int, 'mid' => int, 'high' => int]
 */
function classifyAllRoomsInCity(string $city, PDO $pdo)
{
    global $hybrid_available;

    if (!$hybrid_available) {
        return ['error' => 'Hybrid system not available'];
    }

    try {
        $classifier = new RoomTierClassifier($pdo);
        $result = $classifier->classifyAllRoomsInCity($city);
        error_log("[Price Recommender] Classified city $city: " . json_encode($result));
        return $result;
    } catch (Exception $e) {
        error_log("[Price Recommender] Classification error: " . $e->getMessage());
        return ['error' => $e->getMessage(), 'classified' => 0];
    }
}

/**
 * NEW: Get hybrid model status (for admin dashboard)
 * Shows which tier models are trained for a city
 * 
 * @param string $city - City name
 * @param PDO $pdo - Database connection
 * @return array - Model status for each tier
 */
function getHybridModelStatus(string $city, PDO $pdo)
{
    global $hybrid_available;

    if (!$hybrid_available) {
        return ['error' => 'Hybrid system not available'];
    }

    try {
        $engine = new HybridPricingEngine($pdo);
        $tiers = ['LOW', 'MID', 'HIGH'];
        $status = ['city' => $city, 'tiers' => []];

        foreach ($tiers as $tier) {
            $status['tiers'][$tier] = $engine->getModelStatus($city, $tier);
        }

        return $status;
    } catch (Exception $e) {
        error_log("[Price Recommender] Model status error: " . $e->getMessage());
        return ['error' => $e->getMessage()];
    }
}

?>