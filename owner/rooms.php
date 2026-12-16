<?php
/**
 * ==========================================================
 * BH FINDER - Owner: List Rooms
 * ==========================================================
 * MVC Pattern - Controller
 * Owner views rooms for a specific boarding house
 * ----------------------------------------------------------
 * File: owner/rooms.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../includes/csrf.php';

redirectIfNotOwner();

$ownerId = getCurrentUserId();
$ownerName = getCurrentUserName();
$errors = [];

// Get boarding house ID from URL
$bhId = $_GET['bh_id'] ?? null;

if (!$bhId) {
    $_SESSION['error_message'] = "Boarding house not specified";
    header('Location: boarding_houses.php');
    exit();
}

// Verify ownership of the boarding house
try {
    $stmt = $pdo->prepare(
        "SELECT id, name FROM boarding_houses WHERE id = :id AND owner_id = :owner_id"
    );
    $stmt->execute([
        ':id' => $bhId,
        ':owner_id' => $ownerId
    ]);
    $bh = $stmt->fetch();

    if (!$bh) {
        $_SESSION['error_message'] = "Boarding house not found or you don't have permission";
        header('Location: boarding_houses.php');
        exit();
    }

    $bhName = $bh['name'];

} catch (PDOException $e) {
    error_log("Error fetching boarding house: " . $e->getMessage());
    $_SESSION['error_message'] = "Failed to load boarding house";
    header('Location: boarding_houses.php');
    exit();
}

// Fetch all rooms for this boarding house
try {
    $stmt = $pdo->prepare(
        "SELECT * FROM rooms WHERE bh_id = :bh_id ORDER BY room_number ASC"
    );
    $stmt->execute([':bh_id' => $bhId]);
    $rooms = $stmt->fetchAll(PDO::FETCH_ASSOC);

} catch (PDOException $e) {
    error_log("Error fetching rooms: " . $e->getMessage());
    $rooms = [];
    $error = "Failed to fetch rooms";
}

// Include view
include '../views/owner/owner_rooms_list_view.php';

?>