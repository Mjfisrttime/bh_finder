<?php
require __DIR__ . '/../config/database.php';
require __DIR__ . '/../models/price_recommender.php';

// Test confidence for each city/tier
$stmt = $pdo->query("
    SELECT r.id as room_id, r.room_number, r.price, bh.city, rtc.assigned_tier
    FROM rooms r
    JOIN boarding_houses bh ON r.bh_id = bh.id
    LEFT JOIN room_tier_classifications rtc ON r.id = rtc.room_id
    ORDER BY bh.city, rtc.assigned_tier, r.id
");

echo "\n=== PRICING INSIGHTS PREVIEW ===\n";
echo str_pad('Room', 8) . str_pad('City', 16) . str_pad('Tier', 6) . str_pad('Price', 10) . str_pad('Recommended', 14) . str_pad('Confidence', 12) . "Method\n";
echo str_repeat('-', 90) . "\n";

while ($room = $stmt->fetch(PDO::FETCH_ASSOC)) {
    $amenities = [
        'wifi' => 1,
        'ac' => 0,
        'bathroom' => 1,
        'kitchen' => 0,
        'parking' => 0,
        'tier' => $room['assigned_tier']
    ];

    $rec = getRecommendedPrice($room['city'], 1, $amenities, $pdo);

    echo str_pad('#' . $room['room_number'], 8);
    echo str_pad($room['city'], 16);
    echo str_pad($room['assigned_tier'] ?? 'N/A', 6);
    echo str_pad('₱' . number_format($room['price']), 10);
    echo str_pad('₱' . number_format($rec['recommended_price'] ?? 0), 14);
    echo str_pad(($rec['confidence'] ?? 0) . '%', 12);
    echo ($rec['method'] ?? $rec['error'] ?? 'unknown') . "\n";
}
