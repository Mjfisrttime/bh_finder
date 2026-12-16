<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Edit Boarding House (Day 12)
 * ==========================================================
 * MVC Pattern - Controller
 * Owner edits their own boarding house
 * NOW INCLUDES: Location Picker for updating coordinates
 * ----------------------------------------------------------
 * File: owner/edit_boarding_house.php
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';

// Check if owner is logged in
redirectIfNotOwner();

$ownerId = getCurrentUserId();
$ownerName = getCurrentUserName();
$errors = [];
$form_data = [];

// Get BH ID from URL
$bhId = $_GET['id'] ?? null;

if (!$bhId) {
    $_SESSION['error_message'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

// Fetch the boarding house
try {
    $stmt = $pdo->prepare(
        "SELECT * FROM boarding_houses WHERE id = :id AND owner_id = :owner_id"
    );
    $stmt->execute([
        ':id' => $bhId,
        ':owner_id' => $ownerId
    ]);
    $bh = $stmt->fetch();
    
    if (!$bh) {
        $_SESSION['error_message'] = "Boarding house not found or you don't have permission to edit it";
        header('Location: boarding_houses.php');
        exit();
    }
    
    // Pre-fill form with existing data
    $form_data = $bh;
    
} catch (PDOException $e) {
    error_log("Error fetching boarding house: " . $e->getMessage());
    $_SESSION['error_message'] = "Failed to load boarding house";
    header('Location: boarding_houses.php');
    exit();
}

// Handle form submission
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $form_data['name']           = trim($_POST['name'] ?? '');
    $form_data['address']        = trim($_POST['address'] ?? '');
    $form_data['city']           = trim($_POST['city'] ?? '');
    $form_data['barangay']       = trim($_POST['barangay'] ?? '');
    $form_data['description']    = trim($_POST['description'] ?? '');
    $form_data['contact_number'] = trim($_POST['contact_number'] ?? '');
    $form_data['latitude']       = trim($_POST['latitude'] ?? '');      // ✅ NEW
    $form_data['longitude']      = trim($_POST['longitude'] ?? '');     // ✅ NEW
    
    // Validation
    if (empty($form_data['name'])) {
        $errors[] = "Boarding house name is required";
    }
    if (empty($form_data['address'])) {
        $errors[] = "Address is required";
    }
    if (empty($form_data['city'])) {
        $errors[] = "City is required";
    }
    if (empty($form_data['contact_number'])) {
        $errors[] = "Contact number is required";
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
            $stmt = $pdo->prepare(
                "UPDATE boarding_houses 
                SET name = :name, address = :address, city = :city, 
                    barangay = :barangay, description = :description, 
                    contact_number = :contact_number, latitude = :latitude, 
                    longitude = :longitude, updated_at = NOW()
                WHERE id = :id AND owner_id = :owner_id"
            );
            
            $stmt->execute([
                ':name'           => $form_data['name'],
                ':address'        => $form_data['address'],
                ':city'           => $form_data['city'],
                ':barangay'       => $form_data['barangay'],
                ':description'    => $form_data['description'],
                ':contact_number' => $form_data['contact_number'],
                ':latitude'       => $form_data['latitude'],      // ✅ NEW
                ':longitude'      => $form_data['longitude'],     // ✅ NEW
                ':id'             => $bhId,
                ':owner_id'       => $ownerId
            ]);
            
            error_log("✅ BH Updated - ID: $bhId, Lat: {$form_data['latitude']}, Lng: {$form_data['longitude']}");
            
            $_SESSION['success_message'] = "✅ Boarding house updated successfully with new location!";
            header('Location: boarding_houses.php');
            exit();
            
        } catch (PDOException $e) {
            error_log("Error updating boarding house: " . $e->getMessage());
            $errors[] = "Failed to update boarding house. Please try again.";
        }
    }
}

$page_title = "Edit Boarding House";
$is_edit = true;

// Include view
include '../views/owner/owner_bh_form_view.php';

?>