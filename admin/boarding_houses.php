<?php
// admin/boarding_houses.php
// ADMIN - LIST ALL BOARDING HOUSES

require_once '../includes/auth_check.php';
require_once '../config/database.php';
require_once '../includes/csrf.php';

redirectIfNotAdmin();

// Get all boarding houses with owner info
$stmt = $pdo->prepare("
    SELECT bh.*, u.full_name as owner_name, COUNT(r.id) as room_count
    FROM boarding_houses bh
    LEFT JOIN users u ON bh.owner_id = u.id
    LEFT JOIN rooms r ON bh.id = r.bh_id
    GROUP BY bh.id
    ORDER BY bh.created_at DESC
");
$stmt->execute();
$boarding_houses = $stmt->fetchAll();

$page_title = "Manage Boarding Houses - Admin";
require '../views/admin/admin_bh_list_view.php';
?>