<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Delete Boarding House
 * ==========================================================
 * MVC Pattern - Controller
 * Owner deletes their own boarding house
 * POST + CSRF Protected
 * ----------------------------------------------------------
 * File: owner/delete_boarding_house.php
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
$bhId = $_POST['id'] ?? null;

if (!$bhId) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

try {
    // Verify ownership before deleting
    $stmt = $pdo->prepare("SELECT id FROM boarding_houses WHERE id = :id AND owner_id = :owner_id");
    $stmt->execute([':id' => $bhId, ':owner_id' => $ownerId]);

    if (!$stmt->fetch()) {
        $_SESSION['error_message'] = "Boarding house not found or you don't have permission to delete it";
        header('Location: boarding_houses.php');
        exit();
    }

    // Delete the boarding house (cascade will delete rooms too)
    $stmt = $pdo->prepare("DELETE FROM boarding_houses WHERE id = :id AND owner_id = :owner_id");
    $stmt->execute([':id' => $bhId, ':owner_id' => $ownerId]);

    $_SESSION['success_message'] = "Boarding house deleted successfully!";
    header('Location: boarding_houses.php');
    exit();

} catch (PDOException $e) {
    error_log("Error deleting boarding house: " . $e->getMessage());
    $_SESSION['error_message'] = "Failed to delete boarding house";
    header('Location: boarding_houses.php');
    exit();
}
?>