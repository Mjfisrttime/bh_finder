<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Edit Room (With Photo Upload)
 * ==========================================================
 * MVC Pattern - Controller
 * Owner edits their own room with optional photo change
 * ----------------------------------------------------------
 * File: owner/edit_room.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';
require_once '../models/RoomTierClassifier.php';

redirectIfNotOwner();

$ownerId = getCurrentUserId();
$errors = [];
$form_data = [];

// Get room ID from URL
$roomId = $_GET['id'] ?? null;

if (!$roomId) {
    $_SESSION['error_message'] = "Room not found";
    header('Location: boarding_houses.php');
    exit();
}

// Fetch the room and verify ownership
try {
    $stmt = $pdo->prepare(
        "SELECT r.*, bh.id as bh_id FROM rooms r
         INNER JOIN boarding_houses bh ON r.bh_id = bh.id
         WHERE r.id = :room_id AND bh.owner_id = :owner_id"
    );
    $stmt->execute([
        ':room_id' => $roomId,
        ':owner_id' => $ownerId
    ]);
    $room = $stmt->fetch();
    
    if (!$room) {
        $_SESSION['error_message'] = "Room not found or you don't have permission to edit it";
        header('Location: boarding_houses.php');
        exit();
    }
    
    $bhId = $room['bh_id'];
    $form_data = $room;
    
} catch (PDOException $e) {
    error_log("Error fetching room: " . $e->getMessage());
    $_SESSION['error_message'] = "Failed to load room";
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
    $new_photo_filename = $form_data['photo_filename']; // Keep existing photo by default
    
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
            } else {
                // Delete old photo if it exists
                if (!empty($form_data['photo_filename'])) {
                    $old_photo_path = $upload_dir . '/' . $form_data['photo_filename'];
                    if (file_exists($old_photo_path)) {
                        unlink($old_photo_path);
                    }
                }
                $new_photo_filename = $photo_filename;
            }
        }
    }
    
    // Update if no errors
    if (empty($errors)) {
        try {
            $stmt = $pdo->prepare(
                "UPDATE rooms 
                SET room_number = :room_number, price = :price, capacity = :capacity, 
                    status = :status, has_wifi = :has_wifi, has_ac = :has_ac, 
                    has_bathroom = :has_bathroom, has_kitchen = :has_kitchen, 
                    has_parking = :has_parking, description = :description, 
                    photo_filename = :photo_filename, updated_at = NOW()
                WHERE id = :id"
            );
            
            $stmt->execute([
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
                ':photo_filename' => $new_photo_filename,
                ':id' => $roomId
            ]);

            // 🔄 AUTO RE-CLASSIFICATION (PRICE / AMENITIES / STATUS CHANGED)
            $classifier = new RoomTierClassifier($pdo);
            $classifier->getClassification((int)$roomId);

            $_SESSION['success_message'] = "Room updated successfully!";
            header('Location: rooms.php?bh_id=' . $bhId);
            exit();
            
        } catch (PDOException $e) {
            error_log("Error updating room: " . $e->getMessage());
            $errors[] = "Failed to update room. Please try again.";
        }
    }
}

$page_title = "Edit Room";
$is_edit = true;

// Include view
include '../views/owner/owner_room_form_view.php';

?>