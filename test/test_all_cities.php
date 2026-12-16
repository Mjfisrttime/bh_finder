<?php 
// Show all errors directly in output
ini_set('display_errors', 1);
error_reporting(E_ALL);

require 'config/database.php';
require 'models/RoomTierClassifier.php';
require 'models/AIModel.php';

// Capture error logs
$log_messages = [];
function capture_log($message) {
    global $log_messages;
    $log_messages[] = $message;
    error_log($message);
}

// ===============================================================
// HTML SETUP AND STYLING START
// ===============================================================
echo "<!DOCTYPE html>
<html lang='en'>
<head>
    <meta charset='UTF-8'>
    <title>AI Training Pipeline Report</title>
    <style>
        body { font-family: 'Consolas', 'Courier New', monospace; background-color: #f4f4f9; color: #333; padding: 20px; }
        .container { max-width: 1000px; margin: 0 auto; background: #fff; padding: 20px; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.1); }
        h1 { color: #007bff; border-bottom: 2px solid #007bff; padding-bottom: 10px; }
        h2 { color: #343a40; margin-top: 30px; border-bottom: 1px solid #ccc; padding-bottom: 5px; }
        h3 { color: #28a745; margin-top: 20px; }
        pre { background: #e9ecef; padding: 15px; border-radius: 4px; overflow-x: auto; white-space: pre-wrap; word-wrap: break-word; }
        .city-block { border: 2px solid #007bff; padding: 15px; margin-bottom: 30px; border-radius: 6px; background-color: #e6f0ff; }
        .step-header { font-weight: bold; margin-top: 15px; color: #6f42c1; }
        table { width: 100%; border-collapse: collapse; margin-top: 10px; }
        th, td { border: 1px solid #dee2e6; padding: 8px; text-align: left; }
        th { background-color: #007bff; color: white; }
        .success { color: #28a745; font-weight: bold; }
        .error { color: #dc3545; font-weight: bold; }
        .warning { color: #ffc107; font-weight: bold; }
        .data-table td:nth-child(2), .data-table td:nth-child(3) { text-align: right; }
    </style>
</head>
<body>
<div class='container'>
";

echo "<h1>🤖 AI MODEL TRAINING PIPELINE REPORT</h1>";
// ===============================================================
// HTML SETUP END
// ===============================================================

// Get all cities with rooms
echo "<h2>➡️ STEP 1: Find all cities with available rooms...</h2>";
$stmt = $pdo->query("
    SELECT DISTINCT bh.city, COUNT(r.id) as room_count
    FROM rooms r
    JOIN boarding_houses bh ON r.bh_id = bh.id
    WHERE r.status = 'available'
    GROUP BY bh.city
    ORDER BY room_count DESC
");
$cities = $stmt->fetchAll(PDO::FETCH_ASSOC);

if (empty($cities)) {
    die("<p class='error'>❌ NO DATA: No cities with available rooms found!</p>");
}

echo "<h3>Found " . count($cities) . " cities:</h3>";
echo "<table class='data-table'>
    <tr><th>CITY NAME</th><th>ROOM COUNT</th></tr>";
foreach ($cities as $c) {
    echo "<tr><td>{$c['city']}</td><td>{$c['room_count']}</td></tr>";
}
echo "</table>";

// Test each city
foreach ($cities as $city_data) {
    $city = $city_data['city'];
    $room_count = $city_data['room_count'];
    
    echo "<div class='city-block'>";
    echo "<h2>Processing CITY: **$city** ($room_count rooms)</h2>";
    
    // ========================================
    // 1️⃣ ROOM CLASSIFICATION
    // ========================================
    echo "<div class='step-header'>[1/4] 📊 ROOM CLASSIFICATION</div>";
    
    try {
        $classifier = new RoomTierClassifier($pdo);
        $class_result = $classifier->classifyAllRoomsInCity($city);
        
        if (isset($class_result['error'])) {
            echo "<p class='error'>❌ CLASSIFICATION ERROR: " . $class_result['error'] . "</p>";
            continue;
        }
        
        echo "<p class='success'>✅ Classification Complete:</p>";
        echo "<pre>Total: {$class_result['classified']}\nLOW:   {$class_result['low']}\nMID:   {$class_result['mid']}\nHIGH:  {$class_result['high']}</pre>";
        
        $stats = $classifier->getTierStats($city);
        
        echo "<h4>Tier Quality Stats</h4>";
        echo "<table class='data-table'>
            <tr><th>TIER</th><th>COUNT</th><th>AVG QUALITY SCORE</th></tr>";
        foreach ($stats['by_tier'] as $tier => $data) {
            echo "<tr><td>{$tier}</td><td>{$data['count']}</td><td>" . number_format($data['avg_quality_score'], 4) . "</td></tr>";
        }
        echo "</table>";

    } catch (Exception $e) {
        echo "<p class='error'>❌ CRITICAL CLASSIFICATION ERROR: " . $e->getMessage() . "</p>";
        continue;
    }
    
    // ========================================
    // 2️⃣ TRAINING DATA CHECK
    // ========================================
    echo "<div class='step-header'>[2/4] 💾 TRAINING DATA CHECK</div>";
    
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM training_data WHERE city = ?");
    $stmt->execute([$city]);
    $training_count = $stmt->fetch(PDO::FETCH_ASSOC)['total'];
    
    echo "<p>Samples available: <strong>$training_count</strong></p>";
    
    // Check for minimum samples
    if ($training_count < 10) { 
        echo "<p class='warning'>⚠️ INSUFFICIENT DATA: Need 10+ samples. Skipping training.</p>";
        echo "<p>(HINT: Users need to click rooms to generate training data)</p>";
        continue;
    }
    
    echo "<p class='success'>✅ Sufficient data - proceeding with training.</p>";
    
    // ========================================
    // 3️⃣ MODEL TRAINING
    // ========================================
    echo "<div class='step-header'>[3/4] 🧠 MODEL TRAINING</div>";
    
    $tiers = ['LOW', 'MID', 'HIGH'];
    $successful = 0;
    
    echo "<table class='data-table'>
        <tr><th>TIER</th><th>SAMPLES USED</th><th>FINAL MSE</th></tr>";

    foreach ($tiers as $tier) {
        try {
            $model = new LinearRegressionModel($pdo, $city, $tier);
            $result = $model->trainModel(0.00001, 200);
            
            if (is_array($result) && isset($result['success']) && $result['success']) {
                echo "<tr class='success'><td>✅ $tier</td><td>{$result['samples_used']}</td><td>" . number_format($result['final_error'], 8) . "</td></tr>";
                $successful++;
            } else {
                $error_msg = isset($result['error']) ? $result['error'] : 'Unknown error or no success field';
                echo "<tr class='error'><td>❌ $tier</td><td colspan='2'>**TRAINING FAILED**: {$error_msg}</td></tr>";
            }
        } catch (Throwable $e) {
            echo "<tr class='error'><td>❌ $tier</td><td colspan='2'>**EXCEPTION**: " . $e->getMessage() . " (Line: " . $e->getLine() . ")</td></tr>";
        }
    }
    echo "</table>";
    echo "<p>Trained <strong>$successful/3</strong> models successfully.</p>";
    
    // ========================================
    // 4️⃣ VERIFY SAVED
    // ========================================
    echo "<div class='step-header'>[4/4] 📤 VERIFY SAVED MODELS</div>";
    
    $stmt = $pdo->prepare("
        SELECT tier, training_samples, final_error 
        FROM model_weights_tiered 
        WHERE city = ? 
        ORDER BY tier
    ");
    $stmt->execute([$city]);
    $models = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    if (empty($models)) {
        echo "<p class='warning'>⚠️ No models found in database for $city.</p>";
    } else {
        echo "<p class='success'>✅ Models saved and verified:</p>";
        echo "<table class='data-table'>
            <tr><th>TIER</th><th>SAMPLES</th><th>SAVED MSE</th></tr>";
        foreach ($models as $m) {
            echo "<tr><td>{$m['tier']}</td><td>{$m['training_samples']}</td><td>" . number_format($m['final_error'], 8) . "</td></tr>";
        }
        echo "</table>";
    }
    
    echo "</div> ";
}

// ------------------------------------------------------------------
// FINAL SUMMARY
echo "<h2>=== FINAL SUMMARY: ALL TRAINED MODELS ===</h2>";

$stmt = $pdo->query("
    SELECT city, tier, training_samples, final_error 
    FROM model_weights_tiered 
    ORDER BY city, tier
");
$all_models = $stmt->fetchAll(PDO::FETCH_ASSOC);

if (empty($all_models)) {
    echo "<p class='warning'>⚠️ No models trained yet across all cities.</p>";
    echo "<ul><li>Make sure you have training_data records (users clicks).</li><li>Ensure the full training pipeline completes for a city.</li></ul>";
} else {
    echo "<p class='success'>✅ Summary of all trained models:</p>";
    echo "<table class='data-table'>
        <tr><th>CITY</th><th>TIER</th><th>SAMPLES</th><th>FINAL MSE</th></tr>";

    foreach ($all_models as $m) {
        echo "<tr><td>{$m['city']}</td><td>{$m['tier']}</td><td>{$m['training_samples']}</td><td>" . number_format($m['final_error'], 8) . "</td></tr>";
    }
    echo "</table>";
}

// ------------------------------------------------------------------
// SYSTEM LOGS
echo "<h2>=== SYSTEM LOG OUTPUT ===</h2>";
if (!empty($log_messages)) {
    echo "<h4>Captured Logs:</h4>";
    echo "<pre>" . implode("\n", $log_messages) . "</pre>";
} else {
    echo "<p>No application-captured log messages.</p>";
}

echo "<p>Check standard PHP error log for full details. **ALL TESTS COMPLETE**</p>";

// ===============================================================
// HTML CLOSING
// ===============================================================
echo "</div></body></html>";
?>