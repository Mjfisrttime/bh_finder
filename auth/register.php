<?php
// auth/register.php
// PHP LOGIC - WITH BOOTSTRAP CLASSES

session_start();
require_once '../config/database.php';

// Initialize variables
$email = '';
$full_name = '';
$phone = '';
$errors = [];
$success = false;

// Check if form is submitted
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    
    // Get form data
    $email = trim($_POST['email']);
    $password = $_POST['password'];
    $confirm_password = $_POST['confirm_password'];
    $full_name = trim($_POST['full_name']);
    $phone = trim($_POST['phone']);
    
    // ===== VALIDATION LOGIC =====
    
    // 1. Validate email
    if (empty($email)) {
        $errors[] = "Email is required";
    } elseif (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        $errors[] = "Invalid email format";
    }
    
    // 2. Validate password
    if (empty($password)) {
        $errors[] = "Password is required";
    } elseif (strlen($password) < 6) {
        $errors[] = "Password must be at least 6 characters";
    }
    
    // 3. Check if passwords match
    if ($password !== $confirm_password) {
        $errors[] = "Passwords do not match";
    }
    
    // 4. Validate full name
    if (empty($full_name)) {
        $errors[] = "Full name is required";
    }
    
    // 5. Check if email already exists
    if (empty($errors)) {
        $stmt = $pdo->prepare("SELECT id FROM users WHERE email = ?");
        $stmt->execute([$email]);
        
        if ($stmt->fetch()) {
            $errors[] = "Email already registered";
        }
    }
    
    // ===== DATABASE INSERT LOGIC =====
    
    // If no errors, insert new user
    if (empty($errors)) {
        try {
            // Hash the password
            $hashed_password = password_hash($password, PASSWORD_DEFAULT);
            
            // Insert into database
            $stmt = $pdo->prepare("INSERT INTO users (email, password, role, full_name, phone) VALUES (?, ?, 'owner', ?, ?)");
            
            if ($stmt->execute([$email, $hashed_password, $full_name, $phone])) {
                $success = true;
                // Set success message for login page
                $_SESSION['success_message'] = "Registration successful! You can now login.";
                // Redirect to login
                header('Location: login.php');
                exit();
            } else {
                $errors[] = "Registration failed. Please try again.";
            }
        } catch (PDOException $e) {
            // Log detailed error for debugging
            error_log("Registration error: " . $e->getMessage());
            // Show generic message to user
            $errors[] = "An error occurred. Please try again later.";
        }
    }
}

// Pass data to view
$page_title = "Register - BH Finder";
require '../views/auth/register_view.php';
?>