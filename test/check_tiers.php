<?php
require __DIR__ . '/../config/database.php';

echo "\n=== TRAINING DATA per City/Tier ===\n";
$stmt = $pdo->query("SELECT city, tier, COUNT(*) as cnt FROM training_data GROUP BY city, tier ORDER BY city, tier");
while ($r = $stmt->fetch(PDO::FETCH_ASSOC)) {
    printf("  %-15s %-6s %d samples\n", $r['city'], $r['tier'] ?? 'NULL', $r['cnt']);
}

echo "\n=== ROOM CLASSIFICATIONS ===\n";
$stmt = $pdo->query("SELECT city, assigned_tier, COUNT(*) as cnt FROM room_tier_classifications GROUP BY city, assigned_tier ORDER BY city, assigned_tier");
while ($r = $stmt->fetch(PDO::FETCH_ASSOC)) {
    printf("  %-15s %-6s %d rooms\n", $r['city'], $r['assigned_tier'], $r['cnt']);
}

echo "\n=== MODEL WEIGHTS (TIERED) ===\n";
$stmt = $pdo->query("SELECT city, tier, training_samples FROM model_weights_tiered ORDER BY city, tier");
while ($r = $stmt->fetch(PDO::FETCH_ASSOC)) {
    printf("  %-15s %-6s %d samples\n", $r['city'], $r['tier'], $r['training_samples']);
}

echo "\n=== MIN_SAMPLES CONSTANTS ===\n";
require __DIR__ . '/../models/AIModel.php';
$ref = new ReflectionClass('LinearRegressionModel');
echo "  MIN_SAMPLES_TIER:   " . $ref->getConstant('MIN_SAMPLES_TIER') . "\n";
echo "  MIN_SAMPLES_LEGACY: " . $ref->getConstant('MIN_SAMPLES_LEGACY') . "\n";
