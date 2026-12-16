<?php
// auth/logout.php

// Start session
session_start();

// Destroy all session data
session_destroy();

// Also unset all session variables for extra security
$_SESSION = array();

// Delete session cookie if it exists
if (isset($_COOKIE[session_name()])) {
    setcookie(session_name(), '', time() - 3600, '/');
}

// Redirect to login page with logout message
session_start(); // Start a new clean session for the message
$_SESSION['logout_message'] = "You have been logged out successfully.";

header('Location: login.php');
exit();
?>