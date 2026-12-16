<?php
// admin/delete_boarding_house.php
// DELETE BOARDING HOUSE - POST + CSRF Protected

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

$bh_id = $_POST['id'] ?? 0;

if (!$bh_id) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

try {
    // Delete will cascade to rooms (due to foreign key)
    $stmt = $pdo->prepare("DELETE FROM boarding_houses WHERE id = ?");

    if ($stmt->execute([$bh_id])) {
        $_SESSION['success_message'] = "Boarding house deleted successfully!";
    } else {
        $_SESSION['error_message'] = "Failed to delete boarding house";
    }
} catch (PDOException $e) {
    error_log("Error deleting boarding house: " . $e->getMessage());
    $_SESSION['error_message'] = "An error occurred while deleting the boarding house. Please try again.";
}

header('Location: boarding_houses.php');
exit();
?>