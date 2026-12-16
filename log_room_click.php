<?php
/**
 * ==========================================================
 * log_room_click.php - AJAX Handler for AI Training Data
 * ==========================================================
 * Triggered when user clicks "Contact"
 * Logs implicit feedback for price prediction AI
 * ==========================================================
 */

session_start();
header('Content-Type: application/json');

require_once 'config/database.php';
require_once 'models/search_logger.php';
require_once 'models/ai_training_orchestrator.php';

// ----------------------------------------------------------
// Validate input
// ----------------------------------------------------------
$room_id = isset($_POST['room_id']) ? (int)$_POST['room_id'] : 0;

if ($room_id <= 0) {
    http_response_code(400);
    echo json_encode(['success' => false, 'error' => 'Room ID required']);
    exit;
}

try {
    // ------------------------------------------------------
    // Fetch room + city
    // ------------------------------------------------------
    $sql = "
        SELECT r.price, b.city
        FROM rooms r
        JOIN boarding_houses b ON r.bh_id = b.id
        WHERE r.id = :id
    ";

    $stmt = $pdo->prepare($sql);
    $stmt->execute([':id' => $room_id]);
    $room = $stmt->fetch(PDO::FETCH_ASSOC);

    if (!$room) {
        http_response_code(404);
        echo json_encode(['success' => false, 'error' => 'Room not found']);
        exit;
    }

    // ------------------------------------------------------
    // Build search preferences from session
    // ------------------------------------------------------
    $search_prefs = [
        'budget'   => $_SESSION['last_search_budget']   ?? 5000,
        'wifi'     => $_SESSION['last_search_wifi']     ?? 0,
        'ac'       => $_SESSION['last_search_ac']       ?? 0,
        'bathroom' => $_SESSION['last_search_bathroom'] ?? 0,
        'kitchen'  => $_SESSION['last_search_kitchen']  ?? 0,
        'parking'  => $_SESSION['last_search_parking']  ?? 0,
        'city'     => $_SESSION['last_search_city']     ?? $room['city']
    ];

    // ------------------------------------------------------
    // Log training data (may auto-trigger retraining)
    // ------------------------------------------------------
// Get room tier
    $stmtTier = $pdo->prepare("
        SELECT assigned_tier FROM room_tier_classifications WHERE room_id = ?
    ");
    $stmtTier->execute([$room_id]);
    $tierData = $stmtTier->fetch(PDO::FETCH_ASSOC);
    $tier = $tierData['assigned_tier'] ?? null;

    // Now log with room_id and tier
    $result = logTrainingData(
        $search_prefs,
        [
            'price' => $room['price'],
            'city'  => $room['city']
        ],
        $pdo,
        $_SESSION['user_id'] ?? null,
        $room_id,  // ✅ ADD THIS
        $tier      // ✅ ADD THIS
    );

    // ------------------------------------------------------
    // Respond to AJAX
    // ------------------------------------------------------
    echo json_encode([
        'success' => true,
        'message' => 'Training data logged successfully',
        'training_triggered' => $result['training_triggered'] ?? false
    ]);

} catch (Exception $e) {
    error_log("[Log Click] " . $e->getMessage());
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'error' => 'Internal server error'
    ]);
}
