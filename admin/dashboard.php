<?php
// admin/dashboard.php
// ADMIN DASHBOARD - LOGIC LAYER

require_once '../includes/auth_check.php';
require_once '../config/database.php';

// ===== SECURITY CHECK =====
redirectIfNotAdmin();

// ===== GET STATISTICS =====

try {
    // 1. Total Boarding Houses (using prepared statement)
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM boarding_houses");
    $stmt->execute();
    $total_bh = $stmt->fetch()['total'];
    
    // 2. Total Rooms (using prepared statement)
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM rooms");
    $stmt->execute();
    $total_rooms = $stmt->fetch()['total'];
    
    // 3. Available Rooms (using prepared statement)
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM rooms WHERE status = 'available'");
    $stmt->execute();
    $available_rooms = $stmt->fetch()['total'];
    
    // 4. Total Owners (using prepared statement)
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM users WHERE role = 'owner'");
    $stmt->execute();
    $total_owners = $stmt->fetch()['total'];
    
    // 5. Occupied Rooms (using prepared statement)
    $stmt = $pdo->prepare("SELECT COUNT(*) as total FROM rooms WHERE status = 'occupied'");
    $stmt->execute();
    $occupied_rooms = $stmt->fetch()['total'];
    
} catch (PDOException $e) {
    error_log("Admin dashboard error: " . $e->getMessage());
    $error = "An error occurred while loading statistics. Please try again.";
}

// ===== GET USER INFO =====
$admin_name = getCurrentUserName();
$admin_email = getCurrentUserEmail();

// ===== PAGE TITLE =====
$page_title = "Admin Dashboard - BH Finder";

// ===== LOAD VIEW =====
require '../views/admin/admin_dashboard_view.php';
?>