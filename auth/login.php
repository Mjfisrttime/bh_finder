<?php
// auth/login.php
// PHP LOGIC - WITH BOOTSTRAP CLASSES

session_start();
require_once '../config/database.php';

// Initialize variables
$email = '';
$errors = [];

// Check if form is submitted
if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    // Get form data
    $email = trim($_POST['email']);
    $password = $_POST['password'];

    // ===== VALIDATION LOGIC =====

    if (empty($email)) {
        $errors[] = "Email is required";
    }

    if (empty($password)) {
        $errors[] = "Password is required";
    }

    // ===== DATABASE AUTHENTICATION LOGIC =====

    if (empty($errors)) {
        try {
            // Find user by email
            $stmt = $pdo->prepare("SELECT * FROM users WHERE email = ?");
            $stmt->execute([$email]);
            $user = $stmt->fetch();

            // Verify password
            if ($user && password_verify($password, $user['password'])) {

                // Regenerate session ID to prevent session fixation
                session_regenerate_id(true);

                // LOGIN SUCCESSFUL - Set session variables
                $_SESSION['user_id'] = $user['id'];
                $_SESSION['email'] = $user['email'];
                $_SESSION['role'] = $user['role'];
                $_SESSION['full_name'] = $user['full_name'];
                $_SESSION['logged_in'] = true;

                // Redirect based on role
                if ($user['role'] === 'admin') {
                    header('Location: ../admin/dashboard.php');
                    exit();
                } else {
                    header('Location: ../owner/dashboard.php');
                    exit();
                }
            } else {
                // Login failed
                $errors[] = "Invalid email or password";
            }
        } catch (PDOException $e) {
            // Log detailed error for debugging
            error_log("Login error: " . $e->getMessage());
            // Show generic message to user
            $errors[] = "An error occurred. Please try again later.";
        }
    }
}

// Get success message from session (from registration)
$success_message = isset($_SESSION['success_message']) ? $_SESSION['success_message'] : '';
unset($_SESSION['success_message']);

// Get logout message from session
$logout_message = isset($_SESSION['logout_message']) ? $_SESSION['logout_message'] : '';
unset($_SESSION['logout_message']);

// Pass data to view
$page_title = "Login - BH Finder";
require '../views/auth/login_view.php';
?>