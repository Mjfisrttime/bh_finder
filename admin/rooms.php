<?php
// admin/rooms.php
// LIST ALL ROOMS FOR A BOARDING HOUSE

require_once '../includes/auth_check.php';
require_once '../config/database.php';
require_once '../includes/csrf.php';

redirectIfNotAdmin();

$bh_id = $_GET['bh_id'] ?? 0;

// Fetch boarding house
$stmt = $pdo->prepare("SELECT * FROM boarding_houses WHERE id = ?");
$stmt->execute([$bh_id]);
$bh = $stmt->fetch();

if (!$bh) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

// Fetch all rooms for this BH
$stmt = $pdo->prepare("
    SELECT * FROM rooms WHERE bh_id = ? ORDER BY room_number ASC
");
$stmt->execute([$bh_id]);
$rooms = $stmt->fetchAll();

$page_title = "Manage Rooms - Admin";
require '../views/admin/admin_rooms_list_view.php';
?>