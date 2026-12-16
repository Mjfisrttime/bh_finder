<?php
/**
 * ==========================================================
 * BH FINDER - Analytics Engine
 * ==========================================================
 * Analyzes search_logs and generates insights
 * Used for price recommendations and market analysis
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 1.0
 * ==========================================================
 */

/**
 * Get average budget for a city
 * @param string $city
 * @param PDO $pdo
 * @return array ['avg_budget', 'min_budget', 'max_budget', 'search_count']
 */
function getAverageBudgetByCity($city, PDO $pdo) {
    try {
        $sql = "
            SELECT 
                ROUND(AVG(budget)) as avg_budget,
                MIN(budget) as min_budget,
                MAX(budget) as max_budget,
                COUNT(*) as search_count
            FROM search_logs
            WHERE city = :city
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([':city' => $city]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: [];
    } catch (Exception $e) {
        error_log("[Analytics] Error: " . $e->getMessage());
        return [];
    }
}

/**
 * Get amenity demand % by city
 * @param string $city
 * @param PDO $pdo
 * @return array ['wifi_pct', 'ac_pct', 'bathroom_pct', 'kitchen_pct', 'parking_pct']
 */
function getAmenityDemandByCity($city, PDO $pdo) {
    try {
        $sql = "
            SELECT 
                ROUND((SUM(wants_wifi) / COUNT(*)) * 100) as wifi_pct,
                ROUND((SUM(wants_ac) / COUNT(*)) * 100) as ac_pct,
                ROUND((SUM(wants_bathroom) / COUNT(*)) * 100) as bathroom_pct,
                ROUND((SUM(wants_kitchen) / COUNT(*)) * 100) as kitchen_pct,
                ROUND((SUM(wants_parking) / COUNT(*)) * 100) as parking_pct
            FROM search_logs
            WHERE city = :city
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([':city' => $city]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: [];
    } catch (Exception $e) {
        error_log("[Analytics] Error: " . $e->getMessage());
        return [];
    }
}

/**
 * Get recommended price for amenity combo
 * @param string $city
 * @param array $amenities ['wifi' => 1, 'ac' => 1, ...]
 * @param PDO $pdo
 * @return array ['recommended_price', 'data_points', 'confidence']
 */
function getRecommendedPriceForAmenities($city, $amenities, PDO $pdo) {
    try {
        // Build WHERE clause for amenities
        $conditions = ["city = :city"];
        $params = [':city' => $city];
        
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
        
        $sql = "
            SELECT 
                ROUND(AVG(budget)) as recommended_price,
                COUNT(*) as data_points
            FROM search_logs
            WHERE $whereClause
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $result = $stmt->fetch(PDO::FETCH_ASSOC);
        
        if (!$result || $result['data_points'] < 5) {
            return [
                'recommended_price' => 0,
                'data_points' => $result['data_points'] ?? 0,
                'confidence' => 0,
                'error' => 'Insufficient data (need at least 5 searches)'
            ];
        }
        
        // Calculate confidence (100% at 50+ data points)
        $confidence = min(100, round(($result['data_points'] / 50) * 100));
        
        return [
            'recommended_price' => (int)$result['recommended_price'],
            'data_points' => (int)$result['data_points'],
            'confidence' => $confidence
        ];
    } catch (Exception $e) {
        error_log("[Analytics] Error: " . $e->getMessage());
        return ['error' => 'Database error'];
    }
}

/**
 * Get popular budget ranges
 * @param string $city
 * @param PDO $pdo
 * @return array of [price_range, search_count]
 */
function getPopularBudgetRanges($city, PDO $pdo, $limit = 5) {
    try {
        $sql = "
            SELECT 
                FLOOR(budget / 500) * 500 as price_range,
                COUNT(*) as search_count
            FROM search_logs
            WHERE city = :city
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
            GROUP BY price_range
            ORDER BY search_count DESC
            LIMIT $limit
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([':city' => $city]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
    } catch (Exception $e) {
        error_log("[Analytics] Error: " . $e->getMessage());
        return [];
    }
}

/**
 * Get market statistics for a city
 * @param string $city
 * @param PDO $pdo
 * @return array
 */
function getMarketStats($city, PDO $pdo) {
    try {
        $sql = "
            SELECT 
                COUNT(*) as total_searches,
                ROUND(AVG(budget)) as avg_budget,
                MIN(budget) as min_budget,
                MAX(budget) as max_budget,
                COUNT(DISTINCT DATE(searched_at)) as search_days
            FROM search_logs
            WHERE city = :city
            AND searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([':city' => $city]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: [];
    } catch (Exception $e) {
        error_log("[Analytics] Error: " . $e->getMessage());
        return [];
    }
}

?>