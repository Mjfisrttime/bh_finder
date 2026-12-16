<?php
/**
 * ==========================================================
 * BH FINDER - AI Recommendation Engine (PDO Version v2.2)
 * ==========================================================
 * Enhanced AI-based matching algorithm that evaluates 
 * boarding house rooms based on price, location, and amenities.
 * Supports weighted scoring, dynamic scaling, and visual UI mapping.
 * NOW INCLUDES: Room descriptions for search results
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 2.2 (Enhanced with Descriptions)
 * ==========================================================
 */

// 🔧 Weight Configuration (Adjust if needed)
const PRICE_WEIGHT     = 0.4; // 40%
const LOCATION_WEIGHT  = 0.3; // 30%
const AMENITIES_WEIGHT = 0.3; // 30%

/**
 * 🧮 Calculate match score for a single room.
 *
 * @param array $room
 * @param array $preferences
 * @return int Match score (0–100)
 */
function calculateMatchScore(array $room, array $preferences): int {
    $priceScore = $locationScore = $amenityScore = 0;

    // 💰 PRICE MATCH (weighted)
    if (!empty($preferences['max_budget']) && $room['price'] > 0) {
        $ratio = $preferences['max_budget'] / $room['price'];

        if ($ratio >= 1.0) {
            $priceScore = 100;
        } elseif ($ratio >= 0.9) {
            $priceScore = 80;
        } elseif ($ratio >= 0.8) {
            $priceScore = 60;
        } elseif ($ratio >= 0.6) {
            $priceScore = 40;
        } else {
            $priceScore = 0;
        }
    }

    // 📍 LOCATION MATCH
    if (
        isset($preferences['city'], $room['city']) &&
        strcasecmp(trim($room['city']), trim($preferences['city'])) === 0
    ) {
        $locationScore = 100;
    }

    // 🏠 AMENITIES MATCH (dynamic scaling)
    $amenityFields = [
        'wifi'      => 'has_wifi',
        'ac'        => 'has_ac',
        'bathroom'  => 'has_bathroom',
        'kitchen'   => 'has_kitchen',
        'parking'   => 'has_parking'
    ];

    $wanted = $matched = 0;

    foreach ($amenityFields as $prefKey => $roomKey) {
        if (!empty($preferences[$prefKey])) {
            $wanted++;
            if (!empty($room[$roomKey])) {
                $matched++;
            }
        }
    }

    if ($wanted > 0) {
        $amenityScore = ($matched / $wanted) * 100;
    }

    // ⚖️ Combine weighted scores
    $finalScore = (
        ($priceScore * PRICE_WEIGHT) +
        ($locationScore * LOCATION_WEIGHT) +
        ($amenityScore * AMENITIES_WEIGHT)
    );

    return min(100, round($finalScore));
}

/**
 * 🤖 Generate AI-powered ranked recommendations.
 *
 * @param array $preferences
 * @param PDO $pdo
 * @param int $limit
 * @return array
 */
function getRecommendations(array $preferences, PDO $pdo, int $limit = 20): array {
    try {
        $sql = "
            SELECT 
                r.*, 
                bh.name AS bh_name, 
                bh.address, 
                bh.city, 
                bh.contact_number AS bh_contact,
                bh.latitude,
                bh.longitude,
                r.description,
                rtc.assigned_tier as tier,
                rtc.quality_score,
                rtc.amenity_count
            FROM rooms r
            INNER JOIN boarding_houses bh ON r.bh_id = bh.id
            LEFT JOIN room_tier_classifications rtc ON r.id = rtc.room_id
            WHERE r.status = 'available'
            ORDER BY r.price ASC
        ";

        $stmt = $pdo->query($sql);
        $rooms = $stmt->fetchAll(PDO::FETCH_ASSOC);

        if (empty($rooms)) {
            error_log('[BH Finder] No available rooms found in database');
            return [];
        }

        $recommendations = [];
        foreach ($rooms as $room) {
            // Ensure consistent types
            $room['price']          = (float)$room['price'];
            $room['has_wifi']       = (int)$room['has_wifi'];
            $room['has_ac']         = (int)$room['has_ac'];
            $room['has_bathroom']   = (int)$room['has_bathroom'];
            $room['has_kitchen']    = (int)$room['has_kitchen'];
            $room['has_parking']    = (int)$room['has_parking'];
            $room['latitude']       = (float)($room['latitude'] ?? 0);
            $room['longitude']      = (float)($room['longitude'] ?? 0);
            $room['description']    = $room['description'] ?? '';

            $score = calculateMatchScore($room, $preferences);
            $room['match_score'] = $score;
            $recommendations[] = $room;
        }

        // Sort highest first
        usort($recommendations, fn($a, $b) => $b['match_score'] <=> $a['match_score']);

        return array_slice($recommendations, 0, $limit);

    } catch (PDOException $e) {
        error_log('[BH Finder] getRecommendations error: ' . $e->getMessage());
        return [];
    }
}

/**
 * 📊 Breakdown of scoring components for UI tooltips.
 */
function getScoreBreakdown(array $room, array $preferences): array {
    $breakdown = [
        'price_match' => $room['price'] <= ($preferences['max_budget'] ?? 0),
        'location_match' => (
            isset($preferences['city'], $room['city']) &&
            strcasecmp(trim($room['city']), trim($preferences['city'])) === 0
        ),
        'amenities_matched' => 0,
        'total_amenities_wanted' => 0
    ];

    $amenityFields = [
        'wifi' => 'has_wifi',
        'ac' => 'has_ac',
        'bathroom' => 'has_bathroom',
        'kitchen' => 'has_kitchen',
        'parking' => 'has_parking'
    ];

    foreach ($amenityFields as $prefKey => $roomKey) {
        if (!empty($preferences[$prefKey])) {
            $breakdown['total_amenities_wanted']++;
            if (!empty($room[$roomKey])) {
                $breakdown['amenities_matched']++;
            }
        }
    }

    return $breakdown;
}

/**
 * 🎨 Get Bootstrap badge color for match score display.
 */
function getScoreBadgeColor(int $score): string {
    return $score >= 70 ? 'success' : ($score >= 40 ? 'warning' : 'danger');
}
?>