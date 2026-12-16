<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Add Room (With Photo Upload - FIXED)
 * ==========================================================
 * MVC Pattern - Controller
 * Owner adds a new room with optional photo
 * ----------------------------------------------------------
 * File: owner/add_room.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../models/RoomTierClassifier.php';

redirectIfNotOwner();

$ownerId = getCurrentUserId();
$errors = [];
$form_data = [];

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

// Handle form submission
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $form_data['room_number'] = trim($_POST['room_number'] ?? '');
    $form_data['price'] = trim($_POST['price'] ?? '');
    $form_data['capacity'] = trim($_POST['capacity'] ?? '');
    $form_data['status'] = trim($_POST['status'] ?? 'available');
    $form_data['description'] = trim($_POST['description'] ?? '');
    $form_data['has_wifi'] = isset($_POST['has_wifi']) ? 1 : 0;
    $form_data['has_ac'] = isset($_POST['has_ac']) ? 1 : 0;
    $form_data['has_bathroom'] = isset($_POST['has_bathroom']) ? 1 : 0;
    $form_data['has_kitchen'] = isset($_POST['has_kitchen']) ? 1 : 0;
    $form_data['has_parking'] = isset($_POST['has_parking']) ? 1 : 0;
    $photo_filename = null;
    
    // Validation
    if (empty($form_data['room_number'])) {
        $errors[] = "Room number is required";
    }
    
    if (empty($form_data['price']) || !is_numeric($form_data['price']) || $form_data['price'] <= 0) {
        $errors[] = "Valid price is required";
    }
    
    if (empty($form_data['capacity']) || !is_numeric($form_data['capacity']) || $form_data['capacity'] <= 0) {
        $errors[] = "Valid capacity is required";
    }
    
    // Handle photo upload
    if (isset($_FILES['photo']) && $_FILES['photo']['size'] > 0) {
        $photo = $_FILES['photo'];
        $allowed_types = ['image/jpeg', 'image/png', 'image/gif'];
        $max_size = 5 * 1024 * 1024; // 5MB
        
        if (!in_array($photo['type'], $allowed_types)) {
            $errors[] = "Photo must be JPG, PNG, or GIF";
        } elseif ($photo['size'] > $max_size) {
            $errors[] = "Photo must be smaller than 5MB";
        } else {
            // Generate unique filename
            $photo_filename = time() . '_' . bin2hex(random_bytes(8)) . '.' . pathinfo($photo['name'], PATHINFO_EXTENSION);
            
            // Create uploads directory if it doesn't exist
            $upload_dir = 'uploads/rooms';
            if (!is_dir($upload_dir)) {
                mkdir($upload_dir, 0755, true);
            }
            
            $upload_path = $upload_dir . '/' . $photo_filename;
            
            // Move uploaded file
            if (!move_uploaded_file($photo['tmp_name'], $upload_path)) {
                $errors[] = "Failed to upload photo";
                $photo_filename = null;
            }
        }
    }
    
    // Insert if no errors
    if (empty($errors)) {
        try {
            $stmt = $pdo->prepare(
                "INSERT INTO rooms 
                (bh_id, room_number, price, capacity, status, has_wifi, has_ac, has_bathroom, has_kitchen, has_parking, description, photo_filename)
                VALUES 
                (:bh_id, :room_number, :price, :capacity, :status, :has_wifi, :has_ac, :has_bathroom, :has_kitchen, :has_parking, :description, :photo_filename)"
            );
            
            $stmt->execute([
                ':bh_id' => $bhId,
                ':room_number' => $form_data['room_number'],
                ':price' => $form_data['price'],
                ':capacity' => $form_data['capacity'],
                ':status' => $form_data['status'],
                ':has_wifi' => $form_data['has_wifi'],
                ':has_ac' => $form_data['has_ac'],
                ':has_bathroom' => $form_data['has_bathroom'],
                ':has_kitchen' => $form_data['has_kitchen'],
                ':has_parking' => $form_data['has_parking'],
                ':description' => $form_data['description'],
                ':photo_filename' => $photo_filename
            ]);

            // ✅ GET NEW ROOM ID
            $room_id = (int)$pdo->lastInsertId();

            // ✅ CLASSIFY ROOM (THIS WAS MISSING)
            $classifier = new RoomTierClassifier($pdo);
            $classifier->getClassification($room_id);

            $_SESSION['success_message'] = "Room added successfully!";
            header('Location: rooms.php?bh_id=' . $bhId);
            exit();

            
        } catch (PDOException $e) {
            error_log("Error adding room: " . $e->getMessage());
            $errors[] = "Failed to add room. Please try again.";
            
            // Delete uploaded photo if database insert failed
            if ($photo_filename && file_exists($upload_path)) {
                unlink($upload_path);
            }
        }
    }
}

$page_title = "Add Room";
$is_edit = false;

// Include view
include '../views/owner/owner_room_form_view.php';

?>