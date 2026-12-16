<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Delete Room
 * ==========================================================
 * MVC Pattern - Controller
 * Owner deletes their own room
 * POST + CSRF Protected
 * ----------------------------------------------------------
 * File: owner/delete_room.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../includes/csrf.php';

redirectIfNotOwner();

// Only allow POST requests
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    $_SESSION['error_message'] = "Invalid request method";
    header('Location: boarding_houses.php');
    exit();
}

// Validate CSRF token
verifyCSRFToken();

$ownerId = getCurrentUserId();
$roomId = $_POST['id'] ?? null;

if (!$roomId) {
    $_SESSION['error_message'] = "Room not found";
    header('Location: boarding_houses.php');
    exit();
}

try {
    // Fetch room to get bh_id and verify ownership
    $stmt = $pdo->prepare(
        "SELECT r.id, r.bh_id FROM rooms r
         INNER JOIN boarding_houses bh ON r.bh_id = bh.id
         WHERE r.id = :room_id AND bh.owner_id = :owner_id"
    );
    $stmt->execute([
        ':room_id' => $roomId,
        ':owner_id' => $ownerId
    ]);
    $room = $stmt->fetch();

    if (!$room) {
        $_SESSION['error_message'] = "Room not found or you don't have permission to delete it";
        header('Location: boarding_houses.php');
        exit();
    }

    $bhId = $room['bh_id'];

    // Delete the room
    $stmt = $pdo->prepare("DELETE FROM rooms WHERE id = :id");
    $stmt->execute([':id' => $roomId]);

    $_SESSION['success_message'] = "Room deleted successfully!";
    header('Location: rooms.php?bh_id=' . $bhId);
    exit();

} catch (PDOException $e) {
    error_log("Error deleting room: " . $e->getMessage());
    $_SESSION['error_message'] = "Failed to delete room";
    header('Location: boarding_houses.php');
    exit();
}
?>