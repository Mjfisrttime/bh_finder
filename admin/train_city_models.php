<?php
/**
 * ============================================================
 * train_city_models.php
 * ============================================================
 * Trains ALL pricing models:
 * 1️⃣ Legacy city-level regression
 * 2️⃣ Tiered hybrid regression (LOW / MID / HIGH)
 *
 * Safe to rerun anytime
 * Designed for Capstone / Production use
 * ============================================================
 */

require_once __DIR__ . '/../config/database.php'; // adjust path if needed
require_once __DIR__ . '/../models/AIModel.php';
require_once __DIR__ . '/../models/RoomTierClassifier.php';

echo "=== BH FINDER MODEL TRAINING START ===\n\n";

try {
    // --------------------------------------------------------
    // STEP 1: Get all cities with training data
    // --------------------------------------------------------
    $stmt = $pdo->query("
        SELECT DISTINCT city 
        FROM training_data
        WHERE city IS NOT NULL
    ");
    $cities = $stmt->fetchAll(PDO::FETCH_COLUMN);

    if (empty($cities)) {
        die("❌ No cities found in training_data\n");
    }

    foreach ($cities as $city) {
        echo "🏙️ City: $city\n";

        // ----------------------------------------------------
        // STEP 2: Train LEGACY city-level model
        // ----------------------------------------------------
        echo "  ▶ Training legacy model...\n";
        $legacyModel = new LinearRegressionModel($pdo, $city, null);
        $legacyResult = $legacyModel->trainModel(0.00001, 200);

        if ($legacyResult['success']) {
            echo "    ✅ Legacy trained | Samples: {$legacyResult['samples_used']} | Error: {$legacyResult['final_error']}\n";
        } else {
            echo "    ⚠️ Legacy skipped: {$legacyResult['error']}\n";
        }

        // ----------------------------------------------------
        // STEP 3: Ensure room tiers exist
        // ----------------------------------------------------
        $classifier = new RoomTierClassifier($pdo);
        $tierStats = $classifier->getTierStats($city);

        if (($tierStats['total'] ?? 0) === 0) {
            echo "  ▶ Classifying rooms for $city...\n";
            $classifyResult = $classifier->classifyAllRoomsInCity($city);
            echo "    🧩 Classified: {$classifyResult['classified']} rooms\n";
        }

        // ----------------------------------------------------
        // STEP 4: Train TIERED models
        // ----------------------------------------------------
        $tiers = ['LOW', 'MID', 'HIGH'];

        foreach ($tiers as $tier) {
            echo "  ▶ Training tier [$tier]...\n";

            $tierModel = new LinearRegressionModel($pdo, $city, $tier);
            $tierResult = $tierModel->trainModel(0.00001, 200);

            if ($tierResult['success']) {
                echo "    ✅ $tier trained | Samples: {$tierResult['samples_used']} | Error: {$tierResult['final_error']}\n";
            } else {
                echo "    ⚠️ $tier skipped: {$tierResult['error']}\n";
            }
        }

        echo "\n";
    }

    echo "🎉 ALL TRAINING COMPLETE\n";

} catch (Exception $e) {
    echo "❌ TRAINING FAILED: " . $e->getMessage() . "\n";
}
