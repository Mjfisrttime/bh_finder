<?php
require 'config/database.php';
require 'models/HybridPricingEngine.php';
require 'models/RoomTierClassifier.php';

echo "=== TESTING PREDICTIONS ===\n\n";

$engine = new HybridPricingEngine($pdo);
$classifier = new RoomTierClassifier($pdo);

// Get test rooms
$stmt = $pdo->query("SELECT r.id, r.price, bh.city FROM rooms r JOIN boarding_houses bh ON r.bh_id = bh.id ORDER BY r.id LIMIT 5");
$rooms = $stmt->fetchAll(PDO::FETCH_ASSOC);

if (empty($rooms)) {
    die("❌ No rooms found\n");
}

echo "Testing " . count($rooms) . " rooms:\n\n";

foreach ($rooms as $room) {
    $room_id = $room['id'];
    $actual_price = (int)$room['price'];
    $city = $room['city'];
    
    echo "-------------------------------------------\n";
    echo "Room $room_id (City: $city, Actual Price: ₱" . number_format($actual_price) . ")\n";
    echo "-------------------------------------------\n";
    
    // Classify
    $classification = $classifier->getClassification($room_id);
    echo "Classification:\n";
    echo "   Tier: " . $classification['tier'] . "\n";
    echo "   Score: " . $classification['score'] . "\n";
    echo "   Amenities: " . $classification['amenity_count'] . "\n\n";
    
    // Predict
    $result = $engine->predictPrice($room_id);
    
    if ($result['success']) {
        $predicted = $result['predicted_price'];
        $diff = $predicted - $actual_price;
        $pct = round(($diff / $actual_price) * 100, 1);
        
        echo "Prediction:\n";
        echo "   Predicted: ₱" . number_format($predicted) . "\n";
        echo "   Actual: ₱" . number_format($actual_price) . "\n";
        echo "   Difference: ₱" . number_format($diff) . " ($pct%)\n";
        echo "   Confidence: " . $result['confidence'] . "%\n";
        echo "   Method: " . $result['method'] . "\n";
        echo "   Training samples: " . $result['training_samples'] . "\n";
        
        if ($pct > 50) {
            echo "   Status: ⚠️  Prediction off by more than 50%\n";
        } elseif ($pct > 20) {
            echo "   Status: 🟡 Reasonable estimate\n";
        } else {
            echo "   Status: ✅ Good prediction!\n";
        }
    } else {
        echo "❌ Prediction failed: " . $result['error'] . "\n";
    }
    
    echo "\n";
}

// Summary
echo "============================================================\n";
echo "SUMMARY\n";
echo "============================================================\n";

//$stmt = $pdo->query("SELECT COUNT(*) as total FROM price_predictions_log");
$count = $stmt->fetch()['total'];
echo "Total predictions logged: $count\n";

$stmt = $pdo->query("SELECT * FROM price_predictions_log ORDER BY predicted_at DESC LIMIT 3");
$logs = $stmt->fetchAll(PDO::FETCH_ASSOC);

if (!empty($logs)) {
    echo "\nRecent predictions:\n";
    foreach ($logs as $log) {
        echo "   Room " . $log['room_id'] . " (" . $log['room_tier'] . "): ₱" . number_format($log['predicted_price']) . " (confidence: " . $log['confidence'] . "%)\n";
    }
}

echo "\n✅ Prediction tests complete!\n";
?>