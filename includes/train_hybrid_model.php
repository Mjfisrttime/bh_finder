<?php
/**
 * ============================================================
 * train_hybrid_model.php
 * ============================================================
 * Training script for hybrid tier-based ML models
 * 
 * Usage:
 *   - Run from command line: php train_hybrid_model.php "Tandag"
 *   - Or call from web: http://yourdomain.com/train_hybrid_model.php?city=Tandag
 * 
 * Steps:
 * 1. Classify all rooms in city into LOW/MID/HIGH tiers
 * 2. Train separate Linear Regression for each tier
 * 3. Save tier-specific weights to model_weights_tiered
 * 4. Log training event
 * 
 * Place in: includes/train_hybrid_model.php (or root for web access)
 * ============================================================
 */

// Set timezone for consistent logging
date_default_timezone_set('Asia/Manila');

// Get city from command line or GET parameter
$city = trim($_GET['city'] ?? $argv[1] ?? '');

if (empty($city)) {
    die("Usage: php train_hybrid_model.php <city>\nOr: http://yourdomain.com/train_hybrid_model.php?city=Tandag\n");
}

// Connect to database
require_once __DIR__ . '/../config/database.php';

// Load required classes
require_once __DIR__ . '/../models/AIModel.php';
require_once __DIR__ . '/../models/RoomTierClassifier.php';
require_once __DIR__ . '/../models/HybridPricingEngine.php';

echo "============================================================\n";
echo "HYBRID ML TRAINING - City: $city\n";
echo "============================================================\n";
echo "Start time: " . date('Y-m-d H:i:s') . "\n\n";

// ============================================================
// STEP 1: CLASSIFY ALL ROOMS
// ============================================================

echo "STEP 1: Classifying rooms into tiers...\n";

try {
    $classifier = new RoomTierClassifier($pdo);
    $classification_result = $classifier->classifyAllRoomsInCity($city);

    if (isset($classification_result['error'])) {
        die("❌ Classification failed: " . $classification_result['error'] . "\n");
    }

    echo "✅ Classification complete:\n";
    echo "   Total rooms classified: " . $classification_result['classified'] . "\n";
    echo "   LOW tier:  " . $classification_result['low'] . " rooms\n";
    echo "   MID tier:  " . $classification_result['mid'] . " rooms\n";
    echo "   HIGH tier: " . $classification_result['high'] . " rooms\n\n";

} catch (Exception $e) {
    die("❌ Classification error: " . $e->getMessage() . "\n");
}

// ============================================================
// STEP 2: TRAIN TIER-SPECIFIC MODELS
// ============================================================

echo "STEP 2: Training tier-specific models...\n";
echo "-------\n";

$tiers = ['LOW', 'MID', 'HIGH'];
$training_results = [];

foreach ($tiers as $tier) {
    echo "\nTraining $tier tier model...\n";

    try {
        // Create tier-specific model
        $model = new LinearRegressionModel($pdo, $city, $tier);

        // Train the model
        $result = $model->trainModel();

        if ($result['success']) {
            echo "✅ $tier tier training successful!\n";
            echo "   Samples used:  " . $result['samples_used'] . "\n";
            echo "   Final MSE:     " . $result['final_error'] . "\n";
            echo "   Iterations:    " . $result['iterations'] . "\n";

            $training_results[$tier] = [
                'success' => true,
                'samples' => $result['samples_used'],
                'error' => $result['final_error']
            ];
        } else {
            echo "⚠️  $tier tier training failed: " . ($result['error'] ?? 'unknown error') . "\n";
            echo "   Available samples: " . ($result['samples_available'] ?? 'unknown') . "\n";
            echo "   Needed samples:    " . ($result['samples_needed'] ?? 'unknown') . "\n";

            $training_results[$tier] = [
                'success' => false,
                'error' => $result['error'] ?? 'unknown error'
            ];
        }
    } catch (Exception $e) {
        echo "❌ $tier tier error: " . $e->getMessage() . "\n";
        $training_results[$tier] = [
            'success' => false,
            'error' => $e->getMessage()
        ];
    }
}

// ============================================================
// STEP 3: SUMMARY & VERIFICATION
// ============================================================

echo "\n";
echo "============================================================\n";
echo "TRAINING SUMMARY\n";
echo "============================================================\n";

$successful = 0;
$failed = 0;

foreach ($training_results as $tier => $result) {
    if ($result['success']) {
        echo "✅ $tier:   SUCCESS (samples: " . $result['samples'] . ", MSE: " . $result['error'] . ")\n";
        $successful++;
    } else {
        echo "❌ $tier:   FAILED (" . $result['error'] . ")\n";
        $failed++;
    }
}

echo "\nTotal: " . count($training_results) . " tiers\n";
echo "Successful: $successful\n";
echo "Failed: $failed\n";

// ============================================================
// STEP 4: VERIFY MODELS SAVED
// ============================================================

echo "\n";
echo "STEP 3: Verifying saved models...\n";
echo "-------\n";

try {
    $stmt = $pdo->prepare(
        "SELECT tier, training_samples, final_error, last_trained 
         FROM model_weights_tiered 
         WHERE city = ? 
         ORDER BY tier"
    );
    $stmt->execute([$city]);
    $models = $stmt->fetchAll(PDO::FETCH_ASSOC);

    if (empty($models)) {
        echo "⚠️  No tier models found in database\n";
    } else {
        echo "✅ Models found in database:\n";
        foreach ($models as $model) {
            echo "   " . $model['tier'] . ": " . $model['training_samples'] . " samples, MSE: " . $model['final_error'] . ", Last: " . $model['last_trained'] . "\n";
        }
    }
} catch (Exception $e) {
    echo "⚠️  Could not verify models: " . $e->getMessage() . "\n";
}

// ============================================================
// STEP 5: GET TIER STATISTICS
// ============================================================

echo "\n";
echo "STEP 4: Tier statistics...\n";
echo "-------\n";

try {
    $classifier = new RoomTierClassifier($pdo);
    $stats = $classifier->getTierStats($city);

    echo "✅ Tier distribution:\n";
    echo "   Total rooms: " . $stats['total'] . "\n";
    foreach ($stats['by_tier'] as $tier => $data) {
        echo "   $tier: " . $data['count'] . " rooms (avg quality: " . $data['avg_quality_score'] . ")\n";
    }
} catch (Exception $e) {
    echo "⚠️  Could not get stats: " . $e->getMessage() . "\n";
}

// ============================================================
// FINAL STATUS
// ============================================================

echo "\n";
echo "============================================================\n";
echo "END TIME: " . date('Y-m-d H:i:s') . "\n";
echo "============================================================\n";

if ($successful === count($training_results)) {
    echo "✅ ALL TRAINING COMPLETE - Hybrid model ready!\n";
    echo "\nNext steps:\n";
    echo "1. Test predictions with: getRecommendedPriceHybrid(room_id, \$pdo)\n";
    echo "2. Check model status with: getHybridModelStatus('$city', \$pdo)\n";
    echo "3. View tier breakdown with: getTierBreakdown('$city', \$pdo)\n";
} else {
    echo "⚠️  Training partially complete - Some tiers failed\n";
    echo "\nTroubleshooting:\n";
    echo "- Check if you have enough training data (min 50 samples per tier)\n";
    echo "- Verify rooms are properly classified\n";
    echo "- Check error logs for details\n";
}

echo "\n";

// ============================================================
// HELPER FUNCTION: Test a prediction
// ============================================================

function testPredictionHybrid($room_id, $pdo)
{
    try {
        require_once __DIR__ . '/../models/HybridPricingEngine.php';

        $engine = new HybridPricingEngine($pdo);
        $result = $engine->predictPrice($room_id);

        if ($result['success']) {
            echo "\n✅ TEST PREDICTION for room $room_id:\n";
            echo "   Predicted price: ₱" . number_format($result['predicted_price']) . "\n";
            echo "   Tier: " . $result['tier'] . "\n";
            echo "   Quality score: " . $result['quality_score'] . "\n";
            echo "   Confidence: " . $result['confidence'] . "%\n";
            echo "   Method: " . $result['method'] . "\n";
        } else {
            echo "\n⚠️  TEST PREDICTION FAILED:\n";
            echo "   Error: " . $result['error'] . "\n";
        }
    } catch (Exception $e) {
        echo "\n❌ TEST PREDICTION ERROR: " . $e->getMessage() . "\n";
    }
}

// If run from web with test_room parameter, test a prediction
if (isset($_GET['test_room'])) {
    $room_id = (int) $_GET['test_room'];
    testPredictionHybrid($room_id, $pdo);
}

?>