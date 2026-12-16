<?php
/**
 * ==========================================================
 * BH FINDER - Owner: List Boarding Houses
 * ==========================================================
 * MVC Pattern - Controller
 * Owner can only see their own boarding houses
 * ----------------------------------------------------------
 * File: owner/boarding_houses.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../includes/csrf.php';

// Check if owner is logged in
redirectIfNotOwner();

$ownerId = getCurrentUserId();
$ownerName = getCurrentUserName();

// CONTROLLER - Fetch owner's boarding houses
try {
    $stmt = $pdo->prepare(
        "SELECT * FROM boarding_houses 
         WHERE owner_id = :owner_id 
         ORDER BY created_at DESC"
    );
    $stmt->execute(['owner_id' => $ownerId]);
    $boardingHouses = $stmt->fetchAll(PDO::FETCH_ASSOC);

    // Count rooms for each BH
    foreach ($boardingHouses as &$bh) {
        $stmtRooms = $pdo->prepare("SELECT COUNT(*) as total FROM rooms WHERE bh_id = :bh_id");
        $stmtRooms->execute(['bh_id' => $bh['id']]);
        $roomData = $stmtRooms->fetch();
        $bh['room_count'] = $roomData['total'] ?? 0;
    }

} catch (PDOException $e) {
    error_log("Error fetching boarding houses: " . $e->getMessage());
    $boardingHouses = [];
    $error = "Failed to fetch boarding houses";
}

// VIEW - Include the view template
include '../views/owner/owner_bh_list_view.php';

?>