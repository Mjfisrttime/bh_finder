<?php
// admin/add_room.php
// ADD NEW ROOM

require_once '../includes/auth_check.php';
require_once '../config/database.php';

redirectIfNotAdmin();

$bh_id = $_GET['bh_id'] ?? 0;
$errors = [];
$form_data = ['bh_id' => $bh_id];

// Verify BH exists
$stmt = $pdo->prepare("SELECT * FROM boarding_houses WHERE id = ?");
$stmt->execute([$bh_id]);
$bh = $stmt->fetch();

if (!$bh) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $form_data['room_number'] = trim($_POST['room_number'] ?? '');
    $form_data['price'] = $_POST['price'] ?? '';
    $form_data['capacity'] = $_POST['capacity'] ?? '';
    $form_data['status'] = $_POST['status'] ?? 'available';
    $form_data['has_wifi'] = isset($_POST['has_wifi']) ? 1 : 0;
    $form_data['has_ac'] = isset($_POST['has_ac']) ? 1 : 0;
    $form_data['has_bathroom'] = isset($_POST['has_bathroom']) ? 1 : 0;
    $form_data['has_kitchen'] = isset($_POST['has_kitchen']) ? 1 : 0;
    $form_data['has_parking'] = isset($_POST['has_parking']) ? 1 : 0;
    $form_data['description'] = trim($_POST['description'] ?? '');
    
    // Validation
    if (empty($form_data['room_number'])) $errors[] = "Room number is required";
    if (empty($form_data['price']) || $form_data['price'] < 0) $errors[] = "Valid price is required";
    if (empty($form_data['capacity']) || $form_data['capacity'] < 1) $errors[] = "Capacity must be at least 1";
    
    // Insert if no errors
    if (empty($errors)) {
        try {
            $stmt = $pdo->prepare("
                INSERT INTO rooms 
                (bh_id, room_number, price, capacity, status, has_wifi, has_ac, has_bathroom, has_kitchen, has_parking, description)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ");
            
            if ($stmt->execute([
                $bh_id,
                $form_data['room_number'],
                $form_data['price'],
                $form_data['capacity'],
                $form_data['status'],
                $form_data['has_wifi'],
                $form_data['has_ac'],
                $form_data['has_bathroom'],
                $form_data['has_kitchen'],
                $form_data['has_parking'],
                $form_data['description']
            ])) {
                $_SESSION['success_message'] = "Room added successfully!";
                header('Location: rooms.php?bh_id=' . $bh_id);
                exit();
            }
        } catch (PDOException $e) {
            error_log("Error adding room: " . $e->getMessage());
            $errors[] = "An error occurred while adding the room. Please try again.";
        }
    }
}

$page_title = "Add Room - Admin";
$is_edit = false;
require '../views/admin/admin_room_form_view.php';
?>