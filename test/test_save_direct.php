<?php
ini_set('display_errors', 1);
error_reporting(E_ALL);

require 'config/database.php';

echo "=== DEBUGGING model_weights_tiered SAVE ===\n\n";

// Test 1: Check table exists
echo "TEST 1: Check table structure\n";
try {
    $stmt = $pdo->query("DESCRIBE model_weights_tiered");
    $columns = $stmt->fetchAll(PDO::FETCH_ASSOC);
    echo "✅ Table exists. Columns:\n";
    foreach ($columns as $col) {
        echo "   - " . $col['Field'] . " (" . $col['Type'] . ")\n";
    }
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage() . "\n";
    die();
}

// Test 2: Try direct INSERT
echo "\n\nTEST 2: Try direct INSERT\n";
try {
    $sql = "
        INSERT INTO model_weights_tiered 
        (city, tier, w_budget, w_wifi, w_ac, w_bathroom, w_kitchen, w_parking, bias, training_samples, final_error, last_trained)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
    ";
    
    $stmt = $pdo->prepare($sql);
    $result = $stmt->execute([
        'San Miguel',      // city
        'LOW',             // tier
        0.5,               // w_budget
        0.3,               // w_wifi
        0.2,               // w_ac
        0.1,               // w_bathroom
        0.05,              // w_kitchen
        0.04,              // w_parking
        100.0,             // bias
        51,                // training_samples
        1234.56            // final_error
    ]);
    
    if ($result) {
        echo "✅ Direct INSERT successful!\n";
        echo "   Rows affected: " . $stmt->rowCount() . "\n";
    } else {
        echo "❌ INSERT returned false\n";
    }
    
} catch (PDOException $e) {
    echo "❌ PDOException: " . $e->getMessage() . "\n";
    echo "   Error Code: " . $e->errorInfo[0] . "\n";
    echo "   SQLSTATE: " . $e->errorInfo[1] . "\n";
} catch (Exception $e) {
    echo "❌ Exception: " . $e->getMessage() . "\n";
}

// Test 3: Check if data was inserted
echo "\n\nTEST 3: Verify data was inserted\n";
try {
    $stmt = $pdo->query("SELECT * FROM model_weights_tiered WHERE city = 'San Miguel' AND tier = 'LOW'");
    $row = $stmt->fetch(PDO::FETCH_ASSOC);
    
    if ($row) {
        echo "✅ Data found!\n";
        echo json_encode($row, JSON_PRETTY_PRINT) . "\n";
    } else {
        echo "❌ No data found (INSERT might have failed silently)\n";
    }
    
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage() . "\n";
}

// Test 4: Try UPDATE
echo "\n\nTEST 4: Try UPDATE\n";
try {
    $sql = "
        UPDATE model_weights_tiered
        SET w_budget = ?, final_error = ?
        WHERE city = ? AND tier = ?
    ";
    
    $stmt = $pdo->prepare($sql);
    $result = $stmt->execute([0.6, 999.99, 'San Miguel', 'LOW']);
    
    echo "✅ UPDATE executed\n";
    echo "   Rows affected: " . $stmt->rowCount() . "\n";
    
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage() . "\n";
}

// Test 5: Final check
echo "\n\nTEST 5: Final check - count all rows\n";
$stmt = $pdo->query("SELECT COUNT(*) as total FROM model_weights_tiered");
$count = $stmt->fetch()['total'];
echo "Total rows in model_weights_tiered: $count\n";

echo "\n✅ Debug tests complete!\n";
?>