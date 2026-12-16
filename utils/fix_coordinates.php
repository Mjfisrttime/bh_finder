<?php
/**
 * ==========================================================
 * BH FINDER - Fix Missing Coordinates
 * ==========================================================
 * Updates all boarding houses without coordinates
 * with default location based on their city
 * ----------------------------------------------------------
 */

require_once 'config/database.php';

// Default coordinates by city
$cityCoordinates = [
    'Tandag City' => ['lat' => 9.3373, 'lng' => 126.2426],
    'San Miguel' => ['lat' => 9.0658, 'lng' => 126.1979],
    'Other' => ['lat' => 9.2, 'lng' => 126.2]
];

try {
    // Get all BH without coordinates
    $stmt = $pdo->prepare("
        SELECT id, city FROM boarding_houses 
        WHERE latitude IS NULL OR longitude IS NULL OR latitude = 0 OR longitude = 0
    ");
    $stmt->execute();
    $bhList = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo "Found " . count($bhList) . " boarding houses without coordinates\n";

    if (empty($bhList)) {
        echo "✅ All boarding houses already have coordinates!\n";
        exit;
    }

    // Update each BH with default coordinates based on city
    $updated = 0;
    foreach ($bhList as $bh) {
        $city = $bh['city'] ?? 'Other';
        $coords = $cityCoordinates[$city] ?? $cityCoordinates['Other'];

        $updateStmt = $pdo->prepare("
            UPDATE boarding_houses 
            SET latitude = :lat, longitude = :lng
            WHERE id = :id
        ");

        $result = $updateStmt->execute([
            ':lat' => $coords['lat'],
            ':lng' => $coords['lng'],
            ':id' => $bh['id']
        ]);

        if ($result) {
            $updated++;
            echo "✅ Updated BH ID {$bh['id']} ({$city}) → Lat: {$coords['lat']}, Lng: {$coords['lng']}\n";
        }
    }

    echo "\n✅ Migration complete! Updated $updated boarding houses.\n";

} catch (PDOException $e) {
    echo "❌ Error: " . $e->getMessage();
}
?>

<!-- 
HOW TO USE:
1. Save this as: fix_coordinates.php (in root directory)
2. Go to: http://localhost/bh_finder/fix_coordinates.php
3. It will update all BH without coordinates
4. Then test search results again!
-->