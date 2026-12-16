<?php
/**
 * ==========================================================
 * BH FINDER - Owner Dashboard
 * ==========================================================
 * MVC Pattern - Controller
 * Shows owner's statistics and quick actions
 * ----------------------------------------------------------
 * File: owner/dashboard.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';

// Verify owner is logged in
redirectIfNotOwner();

$ownerId = $_SESSION['user_id'];
$ownerName = $_SESSION['full_name'] ?? 'Owner';
$ownerEmail = $_SESSION['email'] ?? '';

// CONTROLLER - Fetch owner's statistics
try {
    // Total boarding houses owned
    $stmt = $pdo->prepare("SELECT COUNT(*) as count FROM boarding_houses WHERE owner_id = :owner_id");
    $stmt->execute(['owner_id' => $ownerId]);
    $totalBH = $stmt->fetch()['count'];

    // Total rooms across all owner's BHs
    $stmt = $pdo->prepare(
        "SELECT COUNT(*) as count FROM rooms r 
         INNER JOIN boarding_houses bh ON r.bh_id = bh.id 
         WHERE bh.owner_id = :owner_id"
    );
    $stmt->execute(['owner_id' => $ownerId]);
    $totalRooms = $stmt->fetch()['count'];

    // Available rooms
    $stmt = $pdo->prepare(
        "SELECT COUNT(*) as count FROM rooms r 
         INNER JOIN boarding_houses bh ON r.bh_id = bh.id 
         WHERE bh.owner_id = :owner_id AND r.status = 'available'"
    );
    $stmt->execute(['owner_id' => $ownerId]);
    $availableRooms = $stmt->fetch()['count'];

    // Occupied rooms
    $occupiedRooms = $totalRooms - $availableRooms;

    // Average room price
    $stmt = $pdo->prepare(
        "SELECT AVG(r.price) as avg_price FROM rooms r 
         INNER JOIN boarding_houses bh ON r.bh_id = bh.id 
         WHERE bh.owner_id = :owner_id"
    );
    $stmt->execute(['owner_id' => $ownerId]);
    $avgPrice = $stmt->fetch()['avg_price'] ?? 0;

} catch (PDOException $e) {
    error_log("Error fetching owner statistics: " . $e->getMessage());
    $error = "Failed to load dashboard";
}

// VIEW - Include the view template
include '../views/owner/owner_dashboard_view.php';

?>