<?php
/**
 * AJAX Price Preview Handler
 * Real-time price estimation as user selects amenities
 */
require_once '../../config/database.php';
require_once '../../models/HybridPricingEngine.php';
require_once '../../models/RoomTierClassifier.php';

header('Content-Type: application/json');

// Enable error logging for debugging
error_log("=== PRICE PREVIEW REQUEST ===");
error_log("POST: " . print_r($_POST, true));

try {
    // Validate bh_id
    $bhId = (int)($_POST['bh_id'] ?? 0);
    if ($bhId === 0) {
        throw new Exception("Missing or invalid bh_id");
    }
    
    // Get capacity
    $capacity = max(1, (int)($_POST['capacity'] ?? 1));
    
    // Parse amenities (checkboxes only send value if checked)
    $amenities = [
        'has_wifi' => isset($_POST['has_wifi']) ? 1 : 0,
        'has_ac' => isset($_POST['has_ac']) ? 1 : 0,
        'has_bathroom' => isset($_POST['has_bathroom']) ? 1 : 0,
        'has_kitchen' => isset($_POST['has_kitchen']) ? 1 : 0,
        'has_parking' => isset($_POST['has_parking']) ? 1 : 0,
    ];
    
    error_log("Parsed amenities: " . print_r($amenities, true));
    
    // Step 1: Estimate tier from amenities
    $classifier = new RoomTierClassifier($pdo);
    $tierData = $classifier->estimateTierFromAmenities($amenities, $bhId);
    
    error_log("Tier: {$tierData['tier']}, Quality: {$tierData['quality_score']}");
    
    // Step 2: Predict price using hybrid engine
    $engine = new HybridPricingEngine($pdo);
    $result = $engine->predictPreview(
        $bhId,
        $tierData['tier'],
        $amenities,
        $capacity
    );
    
    error_log("Prediction: " . print_r($result, true));
    
    // Return response
    if ($result['success']) {
        echo json_encode([
            'success' => true,
            'tier' => $tierData['tier'],
            'price' => (int)$result['price'],
            'confidence' => (int)$result['confidence'],
            'mode' => $result['mode'],
            'quality_score' => round($tierData['quality_score'], 1),
            'amenity_count' => array_sum($amenities),
            'debug' => [
                'samples' => $result['samples'] ?? 0,
                'method' => $result['mode']
            ]
        ]);
    } else {
        throw new Exception($result['error'] ?? 'Prediction failed');
    }
    
} catch (Exception $e) {
    error_log("ERROR: " . $e->getMessage());
    
    // Return error but with fallback price
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage(),
        'tier' => 'MID',
        'price' => 3000,
        'confidence' => 0,
        'mode' => 'error'
    ]);
}
?>