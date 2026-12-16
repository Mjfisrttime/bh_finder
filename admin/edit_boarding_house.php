<?php
/**
 * ==========================================================
 * BH FINDER - Admin: Edit Boarding House (Leaflet Version)
 * ==========================================================
 * Admin edits boarding house details
 * NOW INCLUDES: Leaflet Location Picker for updating coordinates
 * ----------------------------------------------------------
 * File: admin/edit_boarding_house.php
 */

require_once '../includes/auth_check.php';
require_once '../config/database.php';

redirectIfNotAdmin();

$bh_id = $_GET['id'] ?? 0;
$errors = [];

// Fetch current boarding house
$stmt = $pdo->prepare("SELECT * FROM boarding_houses WHERE id = ?");
$stmt->execute([$bh_id]);
$bh = $stmt->fetch();

if (!$bh) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

$form_data = $bh;
$is_edit = true;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $form_data['owner_id']       = $_POST['owner_id'] ?? '';
    $form_data['name']           = trim($_POST['name'] ?? '');
    $form_data['address']        = trim($_POST['address'] ?? '');
    $form_data['city']           = trim($_POST['city'] ?? '');
    $form_data['barangay']       = trim($_POST['barangay'] ?? '');
    $form_data['description']    = trim($_POST['description'] ?? '');
    $form_data['contact_number'] = trim($_POST['contact_number'] ?? '');
    $form_data['latitude']       = trim($_POST['latitude'] ?? '');      // ✅ NEW
    $form_data['longitude']      = trim($_POST['longitude'] ?? '');     // ✅ NEW
    
    // Validation
    if (empty($form_data['owner_id'])) {
        $errors[] = "Owner is required";
    }
    if (empty($form_data['name'])) {
        $errors[] = "Boarding house name is required";
    }
    if (empty($form_data['address'])) {
        $errors[] = "Address is required";
    }
    if (empty($form_data['city'])) {
        $errors[] = "City is required";
    }
    
    // ===== VALIDATE COORDINATES ===== ✅ NEW
    if (empty($form_data['latitude']) || empty($form_data['longitude'])) {
        $errors[] = "Location is required - please select a location on the map";
    } else {
        // Validate coordinates are numbers
        if (!is_numeric($form_data['latitude']) || !is_numeric($form_data['longitude'])) {
            $errors[] = "Invalid coordinates format";
        } else {
            // Validate coordinates are in Philippines range
            $lat = floatval($form_data['latitude']);
            $lng = floatval($form_data['longitude']);
            
            // Philippines range: Lat 5° to 20°N, Lng 120° to 127°E
            if ($lat < 5.0 || $lat > 20.0 || $lng < 120.0 || $lng > 127.0) {
                $errors[] = "Location must be within Philippines";
            }
        }
    }
    
    // Update if no errors
    if (empty($errors)) {
        try {
            $stmt = $pdo->prepare("
                UPDATE boarding_houses 
                SET owner_id = ?, name = ?, address = ?, city = ?, barangay = ?, 
                    description = ?, contact_number = ?, latitude = ?, longitude = ?, updated_at = NOW()
                WHERE id = ?
            ");
            
            if ($stmt->execute([
                $form_data['owner_id'],
                $form_data['name'],
                $form_data['address'],
                $form_data['city'],
                $form_data['barangay'],
                $form_data['description'],
                $form_data['contact_number'],
                $form_data['latitude'],      // ✅ NEW
                $form_data['longitude'],     // ✅ NEW
                $bh_id
            ])) {
                error_log("✅ BH Updated by Admin - ID: $bh_id, Lat: {$form_data['latitude']}, Lng: {$form_data['longitude']}");
                $_SESSION['success_message'] = "✅ Boarding house updated successfully with new location!";
                header('Location: boarding_houses.php');
                exit();
            }
        } catch (PDOException $e) {
            error_log("Error updating boarding house: " . $e->getMessage());
            $errors[] = "An error occurred while updating the boarding house. Please try again.";
        }
    }
}

// Get all owners (using prepared statement)
$owners_stmt = $pdo->prepare("SELECT id, full_name FROM users WHERE role = 'owner' ORDER BY full_name");
$owners_stmt->execute();
$owners = $owners_stmt->fetchAll();

$page_title = "Edit Boarding House - Admin";
require '../views/admin/admin_bh_form_view.php';
?>