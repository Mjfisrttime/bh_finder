<?php
/**
 * ============================================================
 * RoomTierClassifier.php
 * ============================================================
 * Classifies rooms into LOW/MID/HIGH tier based on:
 * - Number of amenities (0-5)
 * - Price percentile in city
 * 
 * Place in: includes/RoomTierClassifier.php
 * ============================================================
 */

class RoomTierClassifier {
    private PDO $pdo;
    
    const TIER_LOW = 'LOW';
    const TIER_MID = 'MID';
    const TIER_HIGH = 'HIGH';
    
    // Tier score thresholds (quality score 0-1)
    const SCORE_LOW_MAX = 0.33;
    const SCORE_MID_MAX = 0.67;
    
    public function __construct(PDO $pdo) {
        $this->pdo = $pdo;
    }
    
    /**
     * Classify a single room into LOW/MID/HIGH tier
     * 
     * @param int $room_id
     * @return array ['tier' => 'LOW'|'MID'|'HIGH', 'score' => 0.0-1.0, 'amenity_count' => int]
     */
    public function classifyRoom(int $room_id): array {
        try {
            // Step 1: Get room data
            $stmt = $this->pdo->prepare(
                "SELECT r.id, r.price, r.has_wifi, r.has_ac, r.has_bathroom, r.has_kitchen, r.has_parking,
                        bh.city
                 FROM rooms r
                 JOIN boarding_houses bh ON r.bh_id = bh.id
                 WHERE r.id = ?"
            );
            $stmt->execute([$room_id]);
            $room = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if (!$room) {
                error_log("[RoomTierClassifier] Room $room_id not found");
                return ['tier' => self::TIER_MID, 'score' => 0.5, 'amenity_count' => 0];
            }
            
            // FIX 2: Check room status consistency
            /*if (($room['status'] ?? 'available') !== 'available') {
                error_log("[RoomTierClassifier] Room $room_id not available");
                return ['tier' => self::TIER_MID, 'score' => 0.5, 'amenity_count' => 0];
            }*/
            
            // Step 2: Count amenities (0-5) with safety nulls
            // FIX 3: Handle NULL values in amenity columns
            $amenity_count = (int)($room['has_wifi'] ?? 0) + (int)($room['has_ac'] ?? 0) + 
                           (int)($room['has_bathroom'] ?? 0) + (int)($room['has_kitchen'] ?? 0) + 
                           (int)($room['has_parking'] ?? 0);
            
            // Step 3: Get price percentile in city
            // (What % of rooms in this city are cheaper than this room?)
            $stmt = $this->pdo->prepare(
                "SELECT 
                    COUNT(CASE WHEN price <= ? THEN 1 END) * 1.0 / COUNT(*) as percentile
                 FROM rooms r
                 JOIN boarding_houses bh ON r.bh_id = bh.id
                 WHERE bh.city = ? AND r.status = 'available'"
            );
            $stmt->execute([(float)$room['price'], $room['city']]);
            $result = $stmt->fetch(PDO::FETCH_ASSOC);
            $price_percentile = (float)($result['percentile'] ?? 0.5);
            
            // FIX 1: Edge case - single room or all rooms same price
            // Avoid false HIGH tier classification in low-data cities
            if ($price_percentile <= 0 || $price_percentile >= 1) {
                $price_percentile = 0.5;
            }
            
            // Step 4: Calculate quality score
            // 60% from amenities, 40% from price position
            $quality_score = ($amenity_count / 5.0) * 0.6 + $price_percentile * 0.4;
            $quality_score = min(1.0, max(0.0, $quality_score));
            
            // Step 5: Assign tier
            if ($quality_score < self::SCORE_LOW_MAX) {
                $tier = self::TIER_LOW;
            } elseif ($quality_score < self::SCORE_MID_MAX) {
                $tier = self::TIER_MID;
            } else {
                $tier = self::TIER_HIGH;
            }
            
            error_log("[RoomTierClassifier] Room $room_id → $tier (score: " . round($quality_score, 2) . ", amenities: $amenity_count)");
            
            return [
                'tier' => $tier,
                'score' => round($quality_score, 2),
                'amenity_count' => $amenity_count
            ];
            
        } catch (PDOException $e) {
            error_log("[RoomTierClassifier] Error classifying room $room_id: " . $e->getMessage());
            return ['tier' => self::TIER_MID, 'score' => 0.5, 'amenity_count' => 0];
        }
    }
    
    /**
     * Classify ALL rooms in a city
     * Updates room_tier_classifications table
     * 
     * @param string $city
     * @return array ['classified' => int, 'low' => int, 'mid' => int, 'high' => int]
     */
    public function classifyAllRoomsInCity(string $city): array {
        try {
            error_log("[RoomTierClassifier] Starting classification for city: $city");
            
            // Get all rooms in city
            $stmt = $this->pdo->prepare(
                "SELECT r.id FROM rooms r
                 JOIN boarding_houses bh ON r.bh_id = bh.id
                 WHERE bh.city = ? AND r.status = 'available'"
            );
            $stmt->execute([$city]);
            $rooms = $stmt->fetchAll(PDO::FETCH_COLUMN);
            
            if (empty($rooms)) {
                error_log("[RoomTierClassifier] No available rooms found in $city");
                return ['classified' => 0, 'low' => 0, 'mid' => 0, 'high' => 0];
            }
            
            $counts = ['LOW' => 0, 'MID' => 0, 'HIGH' => 0];
            
            foreach ($rooms as $room_id) {
                $classification = $this->classifyRoom($room_id);
                $tier = $classification['tier'];
                $score = $classification['score'];
                $amenities = $classification['amenity_count'];
                
                // Save to database
                $stmt = $this->pdo->prepare(
                    "INSERT INTO room_tier_classifications 
                     (room_id, city, amenity_count, quality_score, assigned_tier, classified_at)
                     VALUES (?, ?, ?, ?, ?, NOW())
                     ON DUPLICATE KEY UPDATE 
                        amenity_count = ?,
                        quality_score = ?,
                        assigned_tier = ?,
                        classified_at = NOW()"
                );
                $stmt->execute([$room_id, $city, $amenities, $score, $tier, $amenities, $score, $tier]);
                
                $counts[$tier]++;
            }
            
            error_log("[RoomTierClassifier] City $city classified: LOW={$counts['LOW']}, MID={$counts['MID']}, HIGH={$counts['HIGH']}");
            
            return [
                'classified' => count($rooms),
                'low' => $counts['LOW'],
                'mid' => $counts['MID'],
                'high' => $counts['HIGH']
            ];
            
        } catch (PDOException $e) {
            error_log("[RoomTierClassifier] Error classifying city $city: " . $e->getMessage());
            return ['classified' => 0, 'low' => 0, 'mid' => 0, 'high' => 0, 'error' => $e->getMessage()];
        }
    }
    
    /**
     * Get classification for a room from cache
     * (Or calculate if not cached)
     * 
     * @param int $room_id
     * @return array
     */
    public function getClassification(int $room_id): array {
        try {
            // Try to get from cache
            $stmt = $this->pdo->prepare(
                "SELECT assigned_tier, quality_score, amenity_count FROM room_tier_classifications WHERE room_id = ?"
            );
            $stmt->execute([$room_id]);
            $cached = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if ($cached) {
                return [
                    'tier' => $cached['assigned_tier'],
                    'score' => (float)$cached['quality_score'],
                    'amenity_count' => (int)$cached['amenity_count'],
                    'cached' => true
                ];
            }
        
            
            // Not cached, calculate and save
        $result = $this->classifyRoom($room_id);

        // 🔥 SAVE RESULT TO DATABASE
        $stmt = $this->pdo->prepare(
            "INSERT INTO room_tier_classifications
            (room_id, city, amenity_count, quality_score, assigned_tier, classified_at)
            VALUES (?, ?, ?, ?, ?, NOW())
            ON DUPLICATE KEY UPDATE
                amenity_count = VALUES(amenity_count),
                quality_score = VALUES(quality_score),
                assigned_tier = VALUES(assigned_tier),
                classified_at = NOW()"
        );

        $stmt->execute([
            $room_id,
            $this->getRoomCity($room_id),
            $result['amenity_count'],
            $result['score'],
            $result['tier']
        ]);

        $result['cached'] = false;
        return $result;

            
        } catch (PDOException $e) {
            error_log("[RoomTierClassifier] Error getting classification: " . $e->getMessage());
            return ['tier' => self::TIER_MID, 'score' => 0.5, 'amenity_count' => 0, 'cached' => false];
        }
    }
    
    private function getRoomCity(int $room_id): string {
    $stmt = $this->pdo->prepare(
        "SELECT bh.city
         FROM rooms r
         JOIN boarding_houses bh ON r.bh_id = bh.id
         WHERE r.id = ?"
    );
    $stmt->execute([$room_id]);
    return (string)$stmt->fetchColumn();
}
/**
 * Estimate tier WITHOUT saving to DB
 * Used for real-time pricing preview
 */
        public function estimateTierFromAmenities(array $amenities, int $bhId): array
        {
            // Count amenities (0–5)
            $amenity_count =
                ($amenities['has_wifi'] ?? 0) +
                ($amenities['has_ac'] ?? 0) +
                ($amenities['has_bathroom'] ?? 0) +
                ($amenities['has_kitchen'] ?? 0) +
                ($amenities['has_parking'] ?? 0);

            // Get city from boarding house
            $stmt = $this->pdo->prepare(
                "SELECT city FROM boarding_houses WHERE id = ?"
            );
            $stmt->execute([$bhId]);
            $city = (string)$stmt->fetchColumn();

            // Price percentile fallback (neutral)
            $price_percentile = 0.5;

            // Quality score
            $quality_score = ($amenity_count / 5) * 0.6 + $price_percentile * 0.4;

            if ($quality_score < self::SCORE_LOW_MAX) {
                $tier = self::TIER_LOW;
            } elseif ($quality_score < self::SCORE_MID_MAX) {
                $tier = self::TIER_MID;
            } else {
                $tier = self::TIER_HIGH;
            }

            return [
                'tier' => $tier,
                'quality_score' => round($quality_score, 2),
                'amenity_count' => $amenity_count,
                'city' => $city
            ];
        }


    
    /**
     * Get tier statistics for a city
     * 
     * @param string $city
     * @return array ['total' => int, 'by_tier' => [...]]
     */
    public function getTierStats(string $city): array {
        try {
            $stmt = $this->pdo->prepare(
                "SELECT assigned_tier, COUNT(*) as count, AVG(quality_score) as avg_score
                 FROM room_tier_classifications
                 WHERE city = ?
                 GROUP BY assigned_tier
                 ORDER BY FIELD(assigned_tier, 'LOW', 'MID', 'HIGH')"
            );
            $stmt->execute([$city]);
            $stats = $stmt->fetchAll(PDO::FETCH_ASSOC);
            
            $by_tier = [];
            $total = 0;
            foreach ($stats as $row) {
                $tier = $row['assigned_tier'];
                $count = (int)$row['count'];
                $by_tier[$tier] = [
                    'count' => $count,
                    'avg_quality_score' => round((float)$row['avg_score'], 2)
                ];
                $total += $count;
            }
            
            return ['total' => $total, 'by_tier' => $by_tier];
            
        } catch (PDOException $e) {
            error_log("[RoomTierClassifier] Error getting tier stats: " . $e->getMessage());
            return ['total' => 0, 'by_tier' => []];
        }
    }
}

?>