<?php
/**
 * ==========================================================
 * BH FINDER - Pricing Insights Dashboard (CONTROLLER)
 * ==========================================================
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../models/price_recommender.php';
require_once '../models/AIModel.php';
require_once '../models/HybridPricingEngine.php';

// Verify owner is logged in
redirectIfNotOwner();

$ownerId = $_SESSION['user_id'];
$ownerName = $_SESSION['full_name'];
$error = null;

try {
    // ======================================================
    // STEP 1: Get owner's boarding houses + rooms
    // ======================================================
    $sql = "
        SELECT 
            bh.id as bh_id,
            bh.name as bh_name,
            bh.city,
            bh.address,
            r.id as room_id,
            r.room_number,
            r.price,
            r.capacity,
            r.has_wifi,
            r.has_ac,
            r.has_bathroom,
            r.has_kitchen,
            r.has_parking,
            r.status,
            r.description
        FROM boarding_houses bh
        LEFT JOIN rooms r ON bh.id = r.bh_id
        WHERE bh.owner_id = :owner_id
        ORDER BY bh.name, r.room_number
    ";

    $stmt = $pdo->prepare($sql);
    $stmt->execute([':owner_id' => $ownerId]);
    $rooms = $stmt->fetchAll(PDO::FETCH_ASSOC);

    // ======================================================
    // STEP 2: Group rooms by boarding house
    // ======================================================
    $bhRooms = [];
    foreach ($rooms as $room) {
        $bhId = $room['bh_id'];

        if (!isset($bhRooms[$bhId])) {
            $bhRooms[$bhId] = [
                'bh_id' => $bhId,
                'bh_name' => $room['bh_name'],
                'city' => $room['city'],
                'address' => $room['address'],
                'rooms' => []
            ];
        }

        if ($room['room_id']) {
            $bhRooms[$bhId]['rooms'][] = $room;
        }
    }

    // ======================================================
    // STEP 3: Market analysis per city
    // ======================================================
    $citiesAnalysis = [];

    if (!empty($bhRooms)) {
        $cities = array_unique(
            array_column($bhRooms, 'city')
        );

        foreach ($cities as $city) {
            if (!$city) continue;

            try {
                $citiesAnalysis[$city] = getMarketAnalysis($city, $pdo);
            } catch (Exception $e) {
                $citiesAnalysis[$city] = [
                    'city' => $city,
                    'stats' => [],
                    'amenities' => [],
                    'budget_ranges' => [],
                    'error' => $e->getMessage()
                ];
            }
        }
    }

    // ======================================================
    // STEP 4: AI MODEL STATUS (LEGACY + TIERS)
    // ======================================================
    $modelStatus = [];
    $hybrid = new HybridPricingEngine($pdo);

    foreach (array_keys($citiesAnalysis) as $city) {
        try {
            $legacyModel = new LinearRegressionModel($pdo, $city);

            $modelStatus[$city] = [
                'legacy' => $legacyModel->getModelStatus(),
                'tiers' => [
                    'LOW'  => $hybrid->getModelStatus($city, 'LOW'),
                    'MID'  => $hybrid->getModelStatus($city, 'MID'),
                    'HIGH' => $hybrid->getModelStatus($city, 'HIGH'),
                ]
            ];

            error_log("[Pricing Insights] Model status loaded for $city");

        } catch (Exception $e) {
            error_log("[Pricing Insights] AI status error for $city: " . $e->getMessage());
            $modelStatus[$city] = [
                'legacy' => ['trained' => false],
                'tiers' => [
                    'LOW' => ['trained' => false],
                    'MID' => ['trained' => false],
                    'HIGH' => ['trained' => false],
                ]
            ];
        }
    }

} catch (Exception $e) {
    error_log("[Pricing Insights] Fatal error: " . $e->getMessage());
    $error = "Failed to load pricing insights.";
    $bhRooms = [];
    $citiesAnalysis = [];
    $modelStatus = [];
}

// ==========================================================
// PASS DATA TO VIEW
// ==========================================================
include '../views/owner/pricing_insights_view.php';
