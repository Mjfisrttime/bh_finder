<?php
/**
 * ==========================================================
 * BH FINDER - AI Training Data Quality Analyzer
 * ==========================================================
 * Comprehensive analysis of training_data table
 * - Sample counts per city
 * - Data quality checks
 * - Amenity distribution
 * - Budget statistics
 * - Duplicate detection
 * - AI readiness assessment
 * ==========================================================
 */

require_once __DIR__ . "/../config/database.php";
$pdo = $conn;

?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>AI Training Data Analyzer</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        
        body {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            padding: 20px;
            min-height: 100vh;
        }
        
        .container { max-width: 1200px; margin: 0 auto; }
        
        .header {
            background: white;
            padding: 25px;
            border-radius: 15px;
            margin-bottom: 20px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.2);
        }
        
        .header h1 {
            color: #667eea;
            margin-bottom: 5px;
            font-size: 28px;
        }
        
        .header p {
            color: #666;
            font-size: 14px;
        }
        
        .card {
            background: white;
            border-radius: 10px;
            padding: 20px;
            margin-bottom: 20px;
            box-shadow: 0 5px 15px rgba(0,0,0,0.1);
        }
        
        .card h3 {
            color: #667eea;
            margin-bottom: 15px;
            font-size: 18px;
            border-bottom: 2px solid #f0f4ff;
            padding-bottom: 10px;
        }
        
        table {
            width: 100%;
            border-collapse: collapse;
            margin: 15px 0;
        }
        
        th {
            background: #f0f4ff;
            color: #667eea;
            padding: 12px;
            text-align: left;
            font-weight: 600;
        }
        
        td {
            padding: 10px 12px;
            border-bottom: 1px solid #e9ecef;
        }
        
        tr:hover { background: #f8f9fa; }
        
        .status-good {
            color: #10b981;
            font-weight: 600;
        }
        
        .status-warning {
            color: #f59e0b;
            font-weight: 600;
        }
        
        .status-error {
            color: #ef4444;
            font-weight: 600;
        }
        
        .progress-bar {
            width: 100%;
            height: 20px;
            background: #e9ecef;
            border-radius: 10px;
            overflow: hidden;
            margin: 8px 0;
        }
        
        .progress-fill {
            height: 100%;
            background: linear-gradient(90deg, #667eea, #764ba2);
            transition: width 0.3s ease;
        }
        
        .stat-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 15px;
            margin: 15px 0;
        }
        
        .stat-box {
            background: #f0f4ff;
            padding: 15px;
            border-radius: 8px;
            border-left: 4px solid #667eea;
        }
        
        .stat-label {
            font-size: 12px;
            color: #667eea;
            font-weight: 600;
            margin-bottom: 5px;
        }
        
        .stat-value {
            font-size: 24px;
            font-weight: 700;
            color: #333;
        }
        
        .warning-box {
            background: #fef3c7;
            border-left: 4px solid #f59e0b;
            padding: 12px;
            margin: 10px 0;
            border-radius: 6px;
            color: #92400e;
            font-size: 14px;
        }
        
        .error-box {
            background: #fee2e2;
            border-left: 4px solid #ef4444;
            padding: 12px;
            margin: 10px 0;
            border-radius: 6px;
            color: #991b1b;
            font-size: 14px;
        }
        
        .success-box {
            background: #ecfdf5;
            border-left: 4px solid #10b981;
            padding: 12px;
            margin: 10px 0;
            border-radius: 6px;
            color: #065f46;
            font-size: 14px;
        }
        
        .readiness-score {
            font-size: 36px;
            font-weight: 700;
            text-align: center;
            margin: 20px 0;
        }
        
        .readiness-excellent { color: #10b981; }
        .readiness-good { color: #3b82f6; }
        .readiness-warning { color: #f59e0b; }
        .readiness-poor { color: #ef4444; }
    </style>
</head>
<body>
    <div class="container">
        
        <!-- Header -->
        <div class="header">
            <h1>🤖 AI Training Data Quality Report</h1>
            <p>Real-time analysis of training_data table</p>
        </div>

        <?php
        
        // ===== 1. SAMPLE COUNT PER CITY =====
        echo "<div class='card'>";
        echo "<h3>📊 Sample Count Per City</h3>";
        
        $sql = "SELECT city, COUNT(*) AS total FROM training_data GROUP BY city ORDER BY total DESC";
        $stmt = $pdo->query($sql);
        $cities = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        if (empty($cities)) {
            echo "<div class='error-box'>❌ No training data found in database</div>";
        } else {
            echo "<table>";
            echo "<tr><th>City</th><th>Samples</th><th>Status</th><th>Progress</th></tr>";
            
            foreach ($cities as $c) {
                $status = "";
                $statusClass = "";
                
                if ($c['total'] < 50) {
                    $status = "Need more data";
                    $statusClass = "status-warning";
                } elseif ($c['total'] < 100) {
                    $status = "Good";
                    $statusClass = "status-good";
                } else {
                    $status = "Excellent";
                    $statusClass = "status-good";
                }
                
                $progress = min(100, ($c['total'] / 50) * 100);
                
                echo "<tr>
                        <td><strong>{$c['city']}</strong></td>
                        <td>{$c['total']}</td>
                        <td><span class='$statusClass'>$status</span></td>
                        <td>
                            <div class='progress-bar'>
                                <div class='progress-fill' style='width: {$progress}%'></div>
                            </div>
                        </td>
                      </tr>";
            }
            
            echo "</table>";
        }
        
        echo "</div>";
        
        // ===== 2. BUDGET STATISTICS =====
        echo "<div class='card'>";
        echo "<h3>💰 Budget Distribution Analysis</h3>";
        
        $sql = "
            SELECT 
                city,
                COUNT(*) as count,
                MIN(budget) as min_budget,
                MAX(budget) as max_budget,
                ROUND(AVG(budget)) as avg_budget,
                ROUND(STDDEV(budget)) as stddev_budget
            FROM training_data
            GROUP BY city
        ";
        $stmt = $pdo->query($sql);
        $budgets = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        if (!empty($budgets)) {
            echo "<table>";
            echo "<tr><th>City</th><th>Min</th><th>Max</th><th>Average</th><th>Std Dev</th></tr>";
            
            foreach ($budgets as $b) {
                echo "<tr>
                        <td>{$b['city']}</td>
                        <td>₱" . number_format($b['min_budget']) . "</td>
                        <td>₱" . number_format($b['max_budget']) . "</td>
                        <td>₱" . number_format($b['avg_budget']) . "</td>
                        <td>₱" . number_format($b['stddev_budget'] ?? 0) . "</td>
                      </tr>";
            }
            
            echo "</table>";
        }
        
        echo "</div>";
        
        // ===== 3. AMENITY VARIETY CHECK =====
        echo "<div class='card'>";
        echo "<h3>🏠 Amenity Distribution</h3>";
        
        $sql = "
            SELECT 
                city,
                COUNT(*) as total,
                SUM(wifi) as wifi_yes,
                SUM(ac) as ac_yes,
                SUM(bathroom) as bath_yes,
                SUM(kitchen) as kitchen_yes,
                SUM(parking) as parking_yes
            FROM training_data
            GROUP BY city
        ";
        $stmt = $pdo->query($sql);
        $amenities = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        if (!empty($amenities)) {
            foreach ($amenities as $a) {
                echo "<h4 style='margin-top: 15px; color: #333;'>{$a['city']}</h4>";
                echo "<div class='stat-grid'>";
                
                $amenityList = [
                    'wifi' => ['WiFi', $a['wifi_yes']],
                    'ac' => ['AC', $a['ac_yes']],
                    'bathroom' => ['Bathroom', $a['bath_yes']],
                    'kitchen' => ['Kitchen', $a['kitchen_yes']],
                    'parking' => ['Parking', $a['parking_yes']]
                ];
                
                foreach ($amenityList as $key => $amenity) {
                    $pct = round(($amenity[1] / $a['total']) * 100, 1);
                    echo "<div class='stat-box'>
                            <div class='stat-label'>{$amenity[0]}</div>
                            <div class='stat-value'>{$pct}%</div>
                            <div class='progress-bar'>
                                <div class='progress-fill' style='width: {$pct}%'></div>
                            </div>
                            <div style='font-size: 11px; color: #667eea;'>{$amenity[1]} of {$a['total']}</div>
                          </div>";
                }
                
                echo "</div>";
            }
        }
        
        echo "</div>";
        
        // ===== 4. DUPLICATE DETECTION =====
        echo "<div class='card'>";
        echo "<h3>🔍 Duplicate Sample Detection</h3>";
        
        $sql = "
            SELECT budget, wifi, ac, bathroom, kitchen, parking, final_price, city, COUNT(*) AS dupe_count
            FROM training_data
            GROUP BY budget, wifi, ac, bathroom, kitchen, parking, final_price, city
            HAVING dupe_count > 1
            ORDER BY dupe_count DESC
        ";
        $stmt = $pdo->query($sql);
        $duplicates = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        if (empty($duplicates)) {
            echo "<div class='success-box'>✅ No duplicate samples detected</div>";
        } else {
            echo "<div class='warning-box'>⚠️ " . count($duplicates) . " duplicate pattern(s) found</div>";
            echo "<table>";
            echo "<tr><th>City</th><th>Budget</th><th>Amenities</th><th>Price</th><th>Count</th></tr>";
            
            foreach ($duplicates as $d) {
                $amenities = ($d['wifi'] ? 'W' : '-') . 
                            ($d['ac'] ? 'A' : '-') . 
                            ($d['bathroom'] ? 'B' : '-') . 
                            ($d['kitchen'] ? 'K' : '-') . 
                            ($d['parking'] ? 'P' : '-');
                
                echo "<tr>
                        <td>{$d['city']}</td>
                        <td>₱" . number_format($d['budget']) . "</td>
                        <td>{$amenities}</td>
                        <td>₱" . number_format($d['final_price']) . "</td>
                        <td><span class='status-warning'>{$d['dupe_count']}x</span></td>
                      </tr>";
            }
            
            echo "</table>";
        }
        
        echo "</div>";
        
        // ===== 5. DATA QUALITY WARNINGS =====
        echo "<div class='card'>";
        echo "<h3>⚠️ Quality Assessment</h3>";
        
        $warnings = [];
        $errors = [];
        $successes = [];
        
        // Check each city
        foreach ($cities as $c) {
            if ($c['total'] < 50) {
                $warnings[] = "City <strong>{$c['city']}</strong> has {$c['total']} samples (need 50 to start training)";
            } else {
                $successes[] = "City <strong>{$c['city']}</strong> has {$c['total']} samples ✓";
            }
        }
        
        // Check amenity imbalance
        foreach ($amenities as $a) {
            if ($a['wifi_yes'] == $a['total']) {
                $errors[] = "{$a['city']}: All samples have WiFi (model can't learn WiFi effect)";
            }
            if ($a['ac_yes'] == $a['total']) {
                $errors[] = "{$a['city']}: All samples have AC (model can't learn AC effect)";
            }
            if ($a['bath_yes'] == $a['total']) {
                $errors[] = "{$a['city']}: All samples have Bathroom (model can't learn effect)";
            }
        }
        
        // Check duplicates
        if (!empty($duplicates)) {
            $warnings[] = "Duplicate patterns detected (may reduce model accuracy)";
        }
        
        // Display
        if (!empty($successes)) {
            foreach ($successes as $s) {
                echo "<div class='success-box'>✅ $s</div>";
            }
        }
        
        if (!empty($warnings)) {
            foreach ($warnings as $w) {
                echo "<div class='warning-box'>⚠️ $w</div>";
            }
        }
        
        if (!empty($errors)) {
            foreach ($errors as $e) {
                echo "<div class='error-box'>❌ $e</div>";
            }
        }
        
        echo "</div>";
        
        // ===== 6. AI READINESS SCORE =====
        echo "<div class='card'>";
        echo "<h3>🚀 AI Model Readiness</h3>";
        
        $totalSamples = array_sum(array_column($cities, 'total'));
        $readiness = 0;
        $readinessClass = "readiness-poor";
        
        if ($totalSamples >= 50) {
            $readiness = 25;
            if ($totalSamples >= 100) $readiness = 50;
            if ($totalSamples >= 200) $readiness = 75;
            if ($totalSamples >= 500) $readiness = 100;
        }
        
        if ($readiness >= 75) {
            $readinessClass = "readiness-excellent";
            $message = "Excellent - Model ready for production";
        } elseif ($readiness >= 50) {
            $readinessClass = "readiness-good";
            $message = "Good - Model can train with decent accuracy";
        } elseif ($readiness >= 25) {
            $readinessClass = "readiness-warning";
            $message = "Fair - Model can train but may be unstable";
        } else {
            $readinessClass = "readiness-poor";
            $message = "Poor - Need more training data";
        }
        
        echo "<div class='readiness-score $readinessClass'>$readiness%</div>";
        echo "<p style='text-align: center; font-size: 16px; color: #333;'>$message</p>";
        
        echo "<div class='stat-grid'>";
        echo "<div class='stat-box'>
                <div class='stat-label'>Total Samples</div>
                <div class='stat-value'>$totalSamples</div>
              </div>";
        echo "<div class='stat-box'>
                <div class='stat-label'>Cities Ready</div>
                <div class='stat-value'>" . count(array_filter($cities, fn($c) => $c['total'] >= 50)) . " / " . count($cities) . "</div>
              </div>";
        echo "</div>";
        
        echo "</div>";
        
        ?>
        
    </div>
</body>
</html>