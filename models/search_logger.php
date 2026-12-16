<?php
/**
 * ==========================================================
 * BH FINDER - Search Logger (UPDATED WITH AUTO-TRAINING)
 * ==========================================================
 * Logs searches + training data
 * AUTO-TRIGGERS model training when conditions are met
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 2.1 (With Orchestrator Integration)
 * ==========================================================
 */

/**
 * Log a search query to the database
 * Called automatically when seeker searches
 * 
 * @param array $preferences (city, max_budget, wifi, ac, bathroom, kitchen, parking)
 * @param PDO $pdo
 * @param int $resultsCount Number of results found
 * @param int $userId (optional) For authenticated users
 * @return int Search log ID or false
 */
require_once __DIR__ . '/ai_training_orchestrator.php';
function logSearch(array $preferences, PDO $pdo, int $resultsCount, ?int $userId = null) {
    try {
        $sql = "
            INSERT INTO search_logs (
                user_id,
                city,
                budget,
                wants_wifi,
                wants_ac,
                wants_bathroom,
                wants_kitchen,
                wants_parking,
                results_count,
                searched_at
            ) VALUES (
                :user_id,
                :city,
                :budget,
                :wants_wifi,
                :wants_ac,
                :wants_bathroom,
                :wants_kitchen,
                :wants_parking,
                :results_count,
                NOW()
            )
        ";

        $stmt = $pdo->prepare($sql);
        $stmt->execute([
            ':user_id' => $userId,
            ':city' => trim($preferences['city'] ?? ''),
            ':budget' => (int)($preferences['max_budget'] ?? 0),
            ':wants_wifi' => (int)($preferences['wifi'] ?? 0),
            ':wants_ac' => (int)($preferences['ac'] ?? 0),
            ':wants_bathroom' => (int)($preferences['bathroom'] ?? 0),
            ':wants_kitchen' => (int)($preferences['kitchen'] ?? 0),
            ':wants_parking' => (int)($preferences['parking'] ?? 0),
            ':results_count' => $resultsCount
        ]);

        error_log('[BH Finder] Search logged: ' . $preferences['city'] . ' - Budget: ₱' . $preferences['max_budget']);
        return $pdo->lastInsertId();

    } catch (PDOException $e) {
        error_log('[BH Finder] Search logging error: ' . $e->getMessage());
        return false;
    }
}

/**
 * 🆕 LOG TRAINING DATA - CRITICAL FOR AI LEARNING
 * 
 * Logs when a user clicks/views a room from search results
 * This captures: what they searched for + what room they clicked
 * This data trains the AI model to predict prices accurately
 * 
 * AUTOMATIC AUTO-TRAINING TRIGGER:
 * After logging training data, this function automatically checks
 * if training should happen (using AITrainingOrchestrator)
 * 
 * @param array $search_preferences User's search criteria (budget, amenities, city)
 * @param array $room_data The room they clicked (price, amenities, city)
 * @param PDO $pdo Database connection
 * @param int $userId (optional) User ID if authenticated
 * @return array ['success' => bool, 'training_triggered' => bool, 'training_result' => array]
 * 
 * USAGE EXAMPLE (in search_results.php):
 * 
 * // When user clicks on a room from search results:
 * $result = logTrainingData(
 *     [
 *         'budget' => 5000,
 *         'wifi' => 1,
 *         'ac' => 1,
 *         'bathroom' => 1,
 *         'kitchen' => 0,
 *         'parking' => 0,
 *         'city' => 'Tandag'
 *     ],
 *     [
 *         'price' => 4800,
 *         'city' => 'Tandag'
 *     ],
 *     $pdo
 * );
 * 
 * // Check result
 * if ($result['training_triggered']) {
 *     error_log("AI Model auto-trained: " . $result['training_result']['message']);
 * }
 */
function logTrainingData(array $search_preferences, array $room_data, PDO $pdo, ?int $userId = null, ?int $room_id = null, ?string $tier = null): array {
    try {
        // Validate required fields
        if (!isset($search_preferences['city']) || !isset($room_data['price'])) {
            error_log('[AI Training] Missing required fields for training data');
            return [
                'success' => false,
                'error' => 'Missing required fields'
            ];
        }
        
        // Extract search criteria
        $budget = (int)($search_preferences['budget'] ?? 5000);
        $wifi = (int)($search_preferences['wifi'] ?? 0);
        $ac = (int)($search_preferences['ac'] ?? 0);
        $bathroom = (int)($search_preferences['bathroom'] ?? 0);
        $kitchen = (int)($search_preferences['kitchen'] ?? 0);
        $parking = (int)($search_preferences['parking'] ?? 0);
        $city = trim($search_preferences['city']);
        
        // Extract room data
        $final_price = (int)$room_data['price'];
        
        // Validate price range (prevent extreme outliers)
        if ($final_price < 500 || $final_price > 500000) {
            error_log("[AI Training] Invalid price: ₱$final_price for city: $city");
            return [
                'success' => false,
                'error' => 'Invalid price range'
            ];
        }
        
        // ============ STEP 1: Insert training data ============
        $sql = "
            INSERT INTO training_data (
                budget,
                wifi,
                ac,
                bathroom,
                kitchen,
                parking,
                final_price,
                city,
                logged_at, room_id, tier
            ) VALUES (
                :budget,
                :wifi,
                :ac,
                :bathroom,
                :kitchen,
                :parking,
                :final_price,
                :city,
                NOW(), :room_id, :tier
            )
        ";
        
        $stmt = $pdo->prepare($sql);
        $result = $stmt->execute([
            ':budget' => $budget,
            ':wifi' => $wifi,
            ':ac' => $ac,
            ':bathroom' => $bathroom,
            ':kitchen' => $kitchen,
            ':parking' => $parking,
            ':final_price' => $final_price,
            ':city' => $city,
            ':room_id' => $room_id,      // ✅ ADD
            ':tier' => $tier   
        ]);
        
        if (!$result) {
            error_log("[AI Training] Failed to insert training data");
            return [
                'success' => false,
                'error' => 'Database insert failed'
            ];
        }
        
        error_log("[AI Training] Data logged: Budget ₱$budget → Room ₱$final_price ($city)");
        
        // ============ STEP 2: Check and auto-train if needed ============
        $training_result = autoTrainIfNeeded($city, $pdo);
        
        return [
            'success' => true,
            'training_triggered' =>
                isset($training_result['success']) &&
                $training_result['success'] === true,
            'training_result' => $training_result
        ];
        
    } catch (PDOException $e) {
        error_log('[AI Training] logTrainingData error: ' . $e->getMessage());
        return [
            'success' => false,
            'error' => $e->getMessage()
        ];
    }
}

/**
 * Get search history for analytics
 * 
 * @param PDO $pdo
 * @param string $city Filter by city (optional)
 * @param int $days Last N days (default: 30)
 * @return array
 */
function getSearchHistory(PDO $pdo, ?string $city = null, int $days = 30): array {
    try {
        $sql = "
            SELECT *
            FROM search_logs
            WHERE searched_at >= DATE_SUB(NOW(), INTERVAL $days DAY)
        ";

        if ($city) {
            $sql .= " AND city = :city";
        }

        $sql .= " ORDER BY searched_at DESC";

        $stmt = $pdo->prepare($sql);
        if ($city) {
            $stmt->execute([':city' => $city]);
        } else {
            $stmt->execute();
        }

        return $stmt->fetchAll(PDO::FETCH_ASSOC);

    } catch (PDOException $e) {
        error_log('[BH Finder] getSearchHistory error: ' . $e->getMessage());
        return [];
    }
}

/**
 * Get training data statistics
 * Shows how much AI training data we have per city
 * 
 * @param PDO $pdo
 * @return array Statistics by city
 */
function getTrainingDataStats(PDO $pdo): array {
    try {
        $sql = "
            SELECT 
                city,
                COUNT(*) as total_samples,
                MIN(final_price) as min_price,
                MAX(final_price) as max_price,
                ROUND(AVG(final_price)) as avg_price,
                MAX(logged_at) as last_logged
            FROM training_data
            GROUP BY city
            ORDER BY total_samples DESC
        ";
        
        $stmt = $pdo->query($sql);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
        
    } catch (PDOException $e) {
        error_log('[AI Training] getTrainingDataStats error: ' . $e->getMessage());
        return [];
    }
}

?>