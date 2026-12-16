<?php
/**
 * Debug training - verbose output to find why trainModel fails
 */
require __DIR__ . '/../config/database.php';
require __DIR__ . '/../models/AIModel.php';

$city = 'San Miguel';
$tiers = ['LOW', 'MID', 'HIGH'];

foreach ($tiers as $tier) {
    echo "\n=== $city / $tier ===\n";

    $model = new LinearRegressionModel($pdo, $city, $tier);
    $status = $model->getModelStatus();
    echo "  Status: samples=" . $status['training_samples'] . ", can_predict=" . ($status['can_predict'] ? 'YES' : 'NO') . "\n";

    // Manually check training_data
    $stmt = $pdo->prepare("SELECT COUNT(*) as cnt FROM training_data WHERE city=? AND tier=?");
    $stmt->execute([$city, $tier]);
    $cnt = $stmt->fetch(PDO::FETCH_ASSOC)['cnt'];
    echo "  Direct DB count: $cnt rows\n";

    // Try training with full error output
    try {
        $result = $model->trainModel(0.00001, 200);
        echo "  trainModel result: " . json_encode($result, JSON_PRETTY_PRINT) . "\n";
    } catch (Throwable $e) {
        echo "  EXCEPTION: " . $e->getMessage() . "\n";
        echo "  File: " . $e->getFile() . ":" . $e->getLine() . "\n";
    }
}
