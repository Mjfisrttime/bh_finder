<?php
/**
 * Debug prediction math step by step
 */
require __DIR__ . '/../config/database.php';
require __DIR__ . '/../models/AIModel.php';

$testCases = [
    ['city' => 'San Miguel', 'tier' => 'HIGH'],
    ['city' => 'San Miguel', 'tier' => 'MID'],
    ['city' => 'San Miguel', 'tier' => 'LOW'],
    ['city' => 'Tandag City', 'tier' => 'HIGH'],
];

foreach ($testCases as $tc) {
    $city = $tc['city'];
    $tier = $tc['tier'];

    echo "\n========== $city / $tier ==========\n";

    $model = new LinearRegressionModel($pdo, $city, $tier);
    $status = $model->getModelStatus();

    echo "Weights: " . json_encode($status['weights']) . "\n";
    echo "Bias: " . $status['bias'] . "\n";
    echo "Samples: " . $status['training_samples'] . "\n";
    echo "Final Error: " . $status['final_error'] . "\n";

    // Show actual training data prices
    $stmt = $pdo->prepare("SELECT AVG(final_price) as avg, MIN(final_price) as min, MAX(final_price) as max FROM training_data WHERE city=? AND tier=?");
    $stmt->execute([$city, $tier]);
    $prices = $stmt->fetch(PDO::FETCH_ASSOC);
    echo "Training data prices: avg=₱" . round($prices['avg']) . " min=₱" . $prices['min'] . " max=₱" . $prices['max'] . "\n";

    // Trace prediction for a room with all features
    $features = ['budget' => 5000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1];

    // Step by step
    $PRICE_MIN = 500;
    $PRICE_MAX = 50000;
    $BINARY_SCALE = 0.3;

    $norm_budget = log1p(5000) / log1p($PRICE_MAX);
    echo "\nPrediction trace (all amenities ON):\n";
    echo "  norm_budget = log1p(5000)/log1p(50000) = " . round($norm_budget, 4) . "\n";
    echo "  amenity inputs = 1 * $BINARY_SCALE = $BINARY_SCALE each\n";

    $w = $status['weights'];
    $b = $status['bias'];

    $raw = ($w['budget'] * $norm_budget) +
        ($w['wifi'] * $BINARY_SCALE) +
        ($w['ac'] * $BINARY_SCALE) +
        ($w['bathroom'] * $BINARY_SCALE) +
        ($w['kitchen'] * $BINARY_SCALE) +
        ($w['parking'] * $BINARY_SCALE) +
        $b;

    echo "  raw prediction = " . round($raw, 6) . "\n";

    $clamped = max(0.0, min(1.0, $raw));
    echo "  clamped [0,1]  = " . round($clamped, 6) . "\n";

    $price = $PRICE_MIN + ($clamped * ($PRICE_MAX - $PRICE_MIN));
    echo "  denormalized   = 500 + ($clamped * 49500) = ₱" . round($price) . "\n";

    // What the actual prediction returns
    $predicted = $model->predictPrice($features);
    echo "  predictPrice() = ₱" . ($predicted ?? 'null') . "\n";

    // Show what target the training data maps to in 0-1
    $avgNorm = ($prices['avg'] - $PRICE_MIN) / ($PRICE_MAX - $PRICE_MIN);
    echo "\n  PROBLEM: avg training price ₱" . round($prices['avg']) . " normalizes to " . round($avgNorm, 4) . " in 0-1 range\n";
    echo "  That's only " . round($avgNorm * 100, 2) . "% of the 500-50000 range!\n";
}
