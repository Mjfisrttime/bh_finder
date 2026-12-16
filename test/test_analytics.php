<?php
/**
 * ==========================================================
 * BH FINDER - Test Analytics Functions
 * ==========================================================
 * Test file to verify analytics work with search_logs data
 * Access: /test_analytics.php (Admin only)
 * ----------------------------------------------------------
 */

session_start();
require_once 'config/database.php';
require_once 'models/analytics_engine.php';

// Check admin access
if (!isset($_SESSION['user_id']) || $_SESSION['role'] !== 'admin') {
    die("❌ Admin access only");
}

?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Test Analytics - BH FINDER</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        body { background: #f8f9fa; padding: 30px; font-family: 'Segoe UI'; }
        .test-card { background: white; padding: 25px; border-radius: 12px; margin-bottom: 20px; box-shadow: 0 2px 10px rgba(0,0,0,0.08); }
        .test-card h4 { color: #667eea; margin-bottom: 15px; font-weight: 700; }
        .result { background: #f8f9fa; padding: 15px; border-radius: 8px; border-left: 4px solid #667eea; font-family: monospace; font-size: 0.9rem; }
        .metric { display: grid; grid-template-columns: 1fr 1fr; gap: 15px; margin-top: 15px; }
        .metric-box { background: #f8f9fa; padding: 12px; border-radius: 6px; text-align: center; }
        .metric-label { font-size: 0.85rem; color: #6c757d; }
        .metric-value { font-size: 1.5rem; font-weight: 700; color: #667eea; }
    </style>
</head>
<body>

<div class="container-fluid">
    <h1 style="color: #667eea; margin-bottom: 30px;">
        📊 Analytics Test Suite
    </h1>

    <?php
    // Get all cities from search_logs
    $sql = "SELECT DISTINCT city FROM search_logs WHERE searched_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)";
    $stmt = $pdo->query($sql);
    $cities = $stmt->fetchAll(PDO::FETCH_COLUMN);

    if (empty($cities)) {
        echo '<div class="alert alert-warning">⚠️ No search logs found. Please do some test searches first!</div>';
    } else {
        
        foreach ($cities as $city) {
            echo '<div class="test-card">';
            echo '<h4>📍 ' . htmlspecialchars($city) . '</h4>';

            // Test 1: Average Budget
            $budgetData = getAverageBudgetByCity($city, $pdo);
            echo '<strong>Test 1: Average Budget</strong>';
            echo '<div class="result">';
            echo json_encode($budgetData, JSON_PRETTY_PRINT | JSON_NUMERIC_CHECK);
            echo '</div>';

            if (!empty($budgetData)) {
                echo '<div class="metric">';
                echo '<div class="metric-box">';
                echo '<div class="metric-label">Average Budget</div>';
                echo '<div class="metric-value">₱' . number_format($budgetData['avg_budget']) . '</div>';
                echo '</div>';
                echo '<div class="metric-box">';
                echo '<div class="metric-label">Searches</div>';
                echo '<div class="metric-value">' . $budgetData['search_count'] . '</div>';
                echo '</div>';
                echo '</div>';
            }

            // Test 2: Amenity Demand
            $amenityData = getAmenityDemandByCity($city, $pdo);
            echo '<strong style="margin-top: 20px; display: block;">Test 2: Amenity Demand %</strong>';
            echo '<div class="result">';
            echo json_encode($amenityData, JSON_PRETTY_PRINT | JSON_NUMERIC_CHECK);
            echo '</div>';

            // Test 3: Market Stats
            $marketStats = getMarketStats($city, $pdo);
            echo '<strong style="margin-top: 20px; display: block;">Test 3: Market Statistics</strong>';
            echo '<div class="result">';
            echo json_encode($marketStats, JSON_PRETTY_PRINT | JSON_NUMERIC_CHECK);
            echo '</div>';

            // Test 4: Popular Budget Ranges
            $budgetRanges = getPopularBudgetRanges($city, $pdo);
            echo '<strong style="margin-top: 20px; display: block;">Test 4: Popular Budget Ranges</strong>';
            echo '<div class="result">';
            echo json_encode($budgetRanges, JSON_PRETTY_PRINT | JSON_NUMERIC_CHECK);
            echo '</div>';

            // Test 5: Recommended Price for WiFi + Bathroom
            $amenities = ['wifi' => 1, 'bathroom' => 1];
            $recommendedPrice = getRecommendedPriceForAmenities($city, $amenities, $pdo);
            echo '<strong style="margin-top: 20px; display: block;">Test 5: Recommended Price (WiFi + Bathroom)</strong>';
            echo '<div class="result">';
            echo json_encode($recommendedPrice, JSON_PRETTY_PRINT | JSON_NUMERIC_CHECK);
            echo '</div>';

            echo '</div>';
        }
    }
    ?>

</div>

</body>
</html>