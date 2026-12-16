<?php
require 'config/database.php';

echo "Clearing all models...\n\n";

// Clear tier models
$pdo->query("TRUNCATE TABLE model_weights_tiered");
echo "✅ Cleared model_weights_tiered\n";

// Clear legacy models
$pdo->query("TRUNCATE TABLE model_weights");
echo "✅ Cleared model_weights\n";

// Clear training logs
$pdo->query("TRUNCATE TABLE model_training_log");
echo "✅ Cleared model_training_log\n";

// Clear room classifications
$pdo->query("TRUNCATE TABLE room_tier_classifications");
echo "✅ Cleared room_tier_classifications\n";

echo "\n✅ All cleared!\n";
?>