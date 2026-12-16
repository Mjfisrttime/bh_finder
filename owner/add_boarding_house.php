<?php
/**
 * ==========================================================
 * BH FINDER - Owner: Add Boarding House (Improved v3)
 * ==========================================================
 * MVC Pattern - Controller
 * Owner adds a new boarding house (auto-assigned to owner)
 * NOW INCLUDES: Latitude & Longitude Capture
 * ----------------------------------------------------------
 * File: owner/add_boarding_house.php
 * Author: Mistiso Judyawon
 * ==========================================================
 */

session_start();
require_once '../config/database.php';
require_once '../includes/auth_check.php';

// Check if owner is logged in
redirectIfNotOwner();

// Initialize data
$ownerId = getCurrentUserId();
$ownerName = getCurrentUserName();
$errors = [];
$form_data = [];

// Handle form submission
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    // Sanitize & collect form data
    $form_data['name']           = trim($_POST['name'] ?? '');
    $form_data['address']        = trim($_POST['address'] ?? '');
    $form_data['city']           = trim($_POST['city'] ?? '');
    $form_data['barangay']       = trim($_POST['barangay'] ?? '');
    $form_data['description']    = trim($_POST['description'] ?? '');
    $form_data['contact_number'] = trim($_POST['contact_number'] ?? '');
    $form_data['latitude']       = trim($_POST['latitude'] ?? '');      // ✅ NEW
    $form_data['longitude']      = trim($_POST['longitude'] ?? '');     // ✅ NEW

    // ===== VALIDATION =====
    if (empty($form_data['name'])) {
        $errors[] = "Boarding house name is required";
    } elseif (strlen($form_data['name']) > 100) {
        $errors[] = "Boarding house name cannot exceed 100 characters";
    }

    if (empty($form_data['address'])) {
        $errors[] = "Address is required";
    }

    if (empty($form_data['city'])) {
        $errors[] = "City is required";
    }

    if (empty($form_data['contact_number'])) {
        $errors[] = "Contact number is required";
    } elseif (!preg_match('/^09\d{9}$/', $form_data['contact_number'])) {
        $errors[] = "Invalid contact number format. Please use 11 digits starting with 09";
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

    // ===== INSERT DATA IF VALID =====
    if (empty($errors)) {
        try {
            $stmt = $pdo->prepare("
                INSERT INTO boarding_houses 
                    (owner_id, name, address, city, barangay, description, contact_number, latitude, longitude)
                VALUES 
                    (:owner_id, :name, :address, :city, :barangay, :description, :contact_number, :latitude, :longitude)
            ");

            $stmt->execute([
                ':owner_id'       => $ownerId,
                ':name'           => $form_data['name'],
                ':address'        => $form_data['address'],
                ':city'           => $form_data['city'],
                ':barangay'       => $form_data['barangay'],
                ':description'    => $form_data['description'],
                ':contact_number' => $form_data['contact_number'],
                ':latitude'       => $form_data['latitude'],      // ✅ NEW
                ':longitude'      => $form_data['longitude']      // ✅ NEW
            ]);

            error_log("✅ BH Added - Name: {$form_data['name']}, Lat: {$form_data['latitude']}, Lng: {$form_data['longitude']}");

            $_SESSION['success_message'] = "✅ Boarding house added successfully with location!";
            header('Location: boarding_houses.php');
            exit();

        } catch (PDOException $e) {
            error_log("Error adding boarding house: " . $e->getMessage());
            $errors[] = "An error occurred while adding the boarding house. Please try again.";
        }
    }
}

// Page setup for view
$page_title = "Add Boarding House";
$is_edit = false;

// VIEW - Include form view
include '../views/owner/owner_bh_form_view.php';

?>