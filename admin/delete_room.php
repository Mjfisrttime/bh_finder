<?php
// admin/delete_room.php
// DELETE ROOM - POST + CSRF Protected

require_once '../includes/auth_check.php';
require_once '../config/database.php';
require_once '../includes/csrf.php';

redirectIfNotAdmin();

// Only allow POST requests
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    $_SESSION['error_message'] = "Invalid request method";
    header('Location: boarding_houses.php');
    exit();
}

// Validate CSRF token
verifyCSRFToken();

$room_id = $_POST['id'] ?? 0;

try {
    // Get room to find BH ID
    $stmt = $pdo->prepare("SELECT bh_id FROM rooms WHERE id = ?");
    $stmt->execute([$room_id]);
    $room = $stmt->fetch();

    if (!$room) {
        $_SESSION['error_message'] = "Room not found";
        header('Location: boarding_houses.php');
        exit();
    }

    $bh_id = $room['bh_id'];

    // Delete room
    $stmt = $pdo->prepare("DELETE FROM rooms WHERE id = ?");

    if ($stmt->execute([$room_id])) {
        $_SESSION['success_message'] = "Room deleted successfully!";
    } else {
        $_SESSION['error_message'] = "Failed to delete room";
    }
} catch (PDOException $e) {
    error_log("Error deleting room: " . $e->getMessage());
    $_SESSION['error_message'] = "An error occurred while deleting the room. Please try again.";
}

header('Location: rooms.php?bh_id=' . ($bh_id ?? ''));
exit();
?>