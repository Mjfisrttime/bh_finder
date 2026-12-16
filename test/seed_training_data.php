<?php
/**
 * Seed realistic training data for LOW and HIGH tiers
 * 
 * This generates training entries based on ACTUAL room prices in each tier,
 * with realistic random variation (±15%). When real users generate data,
 * the new entries will naturally push out these seeds (ORDER BY logged_at DESC LIMIT 500).
 */
require __DIR__ . '/../config/database.php';

$TARGET_PER_TIER = 15; // enough to train (min is 10), gives confidence

// Step 1: Get actual rooms grouped by city+tier
$sql = "
    SELECT r.price, r.has_wifi, r.has_ac, r.has_bathroom, r.has_kitchen, r.has_parking,
           bh.city, rtc.assigned_tier as tier
    FROM rooms r
    JOIN boarding_houses bh ON r.bh_id = bh.id
    JOIN room_tier_classifications rtc ON r.id = rtc.room_id
    ORDER BY bh.city, rtc.assigned_tier
";
$rooms = $pdo->query($sql)->fetchAll(PDO::FETCH_ASSOC);

// Group rooms by city+tier
$groups = [];
foreach ($rooms as $r) {
    $key = $r['city'] . '|' . $r['tier'];
    $groups[$key][] = $r;
}

// Step 2: Check existing training data counts
$existing = [];
$stmt = $pdo->query("SELECT city, tier, COUNT(*) as cnt FROM training_data GROUP BY city, tier");
while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
    $existing[$row['city'] . '|' . $row['tier']] = (int) $row['cnt'];
}

// Step 3: Seed missing data
$insertSql = "INSERT INTO training_data (city, tier, budget, wifi, ac, bathroom, kitchen, parking, final_price, logged_at) 
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
$insertStmt = $pdo->prepare($insertSql);

$totalInserted = 0;

foreach ($groups as $key => $roomList) {
    list($city, $tier) = explode('|', $key);
    $currentCount = $existing[$key] ?? 0;
    $needed = max(0, $TARGET_PER_TIER - $currentCount);

    if ($needed <= 0) {
        echo "[SKIP] $city/$tier - already has $currentCount samples (>= $TARGET_PER_TIER)\n";
        continue;
    }

    echo "[SEED] $city/$tier - has $currentCount, adding $needed...\n";

    // Get price range from actual rooms in this tier
    $prices = array_column($roomList, 'price');
    $avgPrice = array_sum($prices) / count($prices);
    $minPrice = min($prices);
    $maxPrice = max($prices);

    for ($i = 0; $i < $needed; $i++) {
        // Pick a random room from this tier as template
        $template = $roomList[array_rand($roomList)];

        // Vary the budget realistically: ±20% around actual room price
        $variation = mt_rand(80, 120) / 100;
        $budget = round($avgPrice * $variation);

        // Vary final_price slightly: ±15% around actual price
        $priceVariation = mt_rand(85, 115) / 100;
        $finalPrice = round((float) $template['price'] * $priceVariation);

        // Sometimes flip one amenity to add variety (20% chance per amenity)
        $wifi = (mt_rand(1, 5) === 1) ? (1 - (int) $template['has_wifi']) : (int) $template['has_wifi'];
        $ac = (mt_rand(1, 5) === 1) ? (1 - (int) $template['has_ac']) : (int) $template['has_ac'];
        $bathroom = (mt_rand(1, 5) === 1) ? (1 - (int) $template['has_bathroom']) : (int) $template['has_bathroom'];
        $kitchen = (mt_rand(1, 5) === 1) ? (1 - (int) $template['has_kitchen']) : (int) $template['has_kitchen'];
        $parking = (mt_rand(1, 5) === 1) ? (1 - (int) $template['has_parking']) : (int) $template['has_parking'];

        // Spread timestamps over last 60 days for realistic distribution
        $daysAgo = mt_rand(1, 60);
        $hoursAgo = mt_rand(0, 23);
        $loggedAt = date('Y-m-d H:i:s', strtotime("-$daysAgo days -$hoursAgo hours"));

        $insertStmt->execute([
            $city,
            $tier,
            $budget,
            $wifi,
            $ac,
            $bathroom,
            $kitchen,
            $parking,
            $finalPrice,
            $loggedAt
        ]);
        $totalInserted++;
    }
}

echo "\n=== DONE: Inserted $totalInserted new training entries ===\n";

// Step 4: Show final counts
echo "\n=== FINAL TRAINING DATA COUNTS ===\n";
$stmt = $pdo->query("SELECT city, tier, COUNT(*) as cnt FROM training_data GROUP BY city, tier ORDER BY city, tier");
while ($r = $stmt->fetch(PDO::FETCH_ASSOC)) {
    $status = ((int) $r['cnt'] >= 10) ? '✓ READY' : '✗ NEED MORE';
    printf("  %-15s %-6s %3d samples  %s\n", $r['city'], $r['tier'], $r['cnt'], $status);
}
