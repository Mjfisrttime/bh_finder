<?php
// Set up HTML and CSS styles
echo "<!DOCTYPE html>
<html lang='en'>
<head>
    <meta charset='UTF-8'>
    <title>Room Classification Test Report</title>
    <style>
        body { font-family: 'Consolas', 'Courier New', monospace; background-color: #f4f4f9; color: #333; padding: 20px; }
        .container { max-width: 800px; margin: 0 auto; background: #fff; padding: 20px; border-radius: 8px; box-shadow: 0 4px 8px rgba(0,0,0,0.1); }
        h1 { color: #17a2b8; border-bottom: 2px solid #17a2b8; padding-bottom: 10px; }
        h2 { color: #343a40; margin-top: 30px; border-bottom: 1px solid #ccc; padding-bottom: 5px; }
        .debug-block { background: #e9ecef; padding: 15px; border-radius: 4px; margin-bottom: 20px; }
        .test-section { border-left: 5px solid #007bff; padding-left: 15px; margin-bottom: 20px; }
        .success { color: #28a745; font-weight: bold; }
        .error { color: #dc3545; font-weight: bold; }
        .warning { color: #ffc107; font-weight: bold; }
        table { width: 100%; border-collapse: collapse; margin-top: 10px; }
        th, td { border: 1px solid #dee2e6; padding: 8px; text-align: left; }
        th { background-color: #17a2b8; color: white; }
        .data-table td:nth-child(2), .data-table td:nth-child(3) { text-align: right; }
    </style>
</head>
<body>
<div class='container'>
";

// Core PHP logic
require 'config/database.php';
require 'models/RoomTierClassifier.php';

echo "<h1>=== TESTING ROOM CLASSIFICATION ===</h1>";

// ===============================================================
// DEBUG SECTION
// ===============================================================
echo "<h2>🔍 DEBUG: Database Data Check</h2>";
echo "<div class='debug-block'>";

$stmt = $pdo->query("SELECT COUNT(*) as total FROM rooms");
$total = $stmt->fetch()['total'];
echo "<p>Total rooms in DB: <strong>$total</strong></p>";

$stmt = $pdo->query("SELECT COUNT(*) as available FROM rooms WHERE status = 'available'");
$available = $stmt->fetch()['available'];
echo "<p>Available rooms: <strong>$available</strong></p>";

$stmt = $pdo->query("
    SELECT COUNT(*) as tandag FROM rooms r
    JOIN boarding_houses bh ON r.bh_id = bh.id
    WHERE bh.city = 'Tandag'
");
$tandag = $stmt->fetch()['tandag'];
echo "<p>Total Tandag rooms: <strong>$tandag</strong></p>";

$stmt = $pdo->query("
    SELECT COUNT(*) as tandag_available FROM rooms r
    JOIN boarding_houses bh ON r.bh_id = bh.id
    WHERE bh.city = 'Tandag' AND r.status = 'available'
");
$tandag_avail = $stmt->fetch()['tandag_available'];
echo "<p>Available Tandag rooms: <strong>$tandag_avail</strong></p>";

echo "</div> ";

$classifier = new RoomTierClassifier($pdo);
$city = 'Tandag City';

// ===============================================================
// TEST 1: Classify all rooms
// ===============================================================
echo "<h2>🧪 TEST 1: Classifying all rooms in $city</h2>";
echo "<div class='test-section'>";

$result = $classifier->classifyAllRoomsInCity($city);

if (isset($result['error'])) {
    echo "<p class='error'>❌ Error: " . $result['error'] . "</p>";
} else {
    echo "<p class='success'>✅ Classification complete:</p>";
    echo "<table class='data-table'>
        <tr><th>Tier</th><th>Count</th></tr>
        <tr><td>Total Classified</td><td>{$result['classified']}</td></tr>
        <tr><td>LOW</td><td>{$result['low']}</td></tr>
        <tr><td>MID</td><td>{$result['mid']}</td></tr>
        <tr><td>HIGH</td><td>{$result['high']}</td></tr>
    </table>";
}

echo "</div> ";

// ===============================================================
// TEST 2: Get individual room classification
// ===============================================================
echo "<h2>🧪 TEST 2: Getting classification for specific room</h2>";
echo "<div class='test-section'>";

$stmt = $pdo->query("SELECT id FROM rooms LIMIT 1");
$room = $stmt->fetch(PDO::FETCH_ASSOC);

if ($room) {
    $room_id = $room['id'];
    $classification = $classifier->getClassification($room_id);
    echo "<p>Checking Room ID: <strong>$room_id</strong></p>";
    echo "<table class='data-table'>
        <tr><th>Metric</th><th>Value</th></tr>
        <tr><td>Tier</td><td><span class='success'>{$classification['tier']}</span></td></tr>
        <tr><td>Quality Score</td><td>" . number_format($classification['score'], 4) . "</td></tr>
        <tr><td>Amenity Count</td><td>{$classification['amenity_count']}</td></tr>
    </table>";
} else {
    echo "<p class='warning'>⚠️ No rooms found to test individual classification.</p>";
}

echo "</div> ";

// ===============================================================
// TEST 3: Get tier statistics
// ===============================================================
echo "<h2>🧪 TEST 3: Getting tier statistics</h2>";
echo "<div class='test-section'>";

$stats = $classifier->getTierStats($city);

echo "<p>Total rooms checked: <strong>{$stats['total']}</strong></p>";
echo "<table class='data-table'>
    <tr><th>TIER</th><th>COUNT</th><th>AVERAGE QUALITY SCORE</th></tr>";

foreach ($stats['by_tier'] as $tier => $data) {
    $class = ($data['count'] > 0) ? 'success' : 'warning';
    echo "<tr>
        <td><span class='{$class}'>$tier</span></td>
        <td>{$data['count']}</td>
        <td>" . number_format($data['avg_quality_score'], 4) . "</td>
    </tr>";
}
echo "</table>";

echo "</div> ";

echo "<h2>✅ CLASSIFICATION TESTS COMPLETE!</h2>";

// HTML CLOSING
echo "</div></body></html>";
?>