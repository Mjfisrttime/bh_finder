<?php
// includes/session.php
// SESSION MANAGEMENT UTILITY FILE

// Harden session cookie settings before starting session
if (session_status() === PHP_SESSION_NONE) {
    ini_set('session.cookie_httponly', 1);
    ini_set('session.use_strict_mode', 1);
    ini_set('session.cookie_samesite', 'Lax');
    // Enable secure cookies when HTTPS is available
    if (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] === 'on') {
        ini_set('session.cookie_secure', 1);
    }
    session_start();
}

// ===== HELPER FUNCTIONS =====

/**
 * Check if user is logged in
 * Returns: true/false
 */
function isLoggedIn()
{
    return isset($_SESSION['user_id']) && isset($_SESSION['logged_in']);
}

/**
 * Check if user is admin
 * Returns: true/false
 */
function isAdmin()
{
    return isLoggedIn() && $_SESSION['role'] === 'admin';
}

/**
 * Check if user is owner
 * Returns: true/false
 */
function isOwner()
{
    return isLoggedIn() && $_SESSION['role'] === 'owner';
}

/**
 * Get current user ID
 * Returns: int or null
 */
function getCurrentUserId()
{
    return $_SESSION['user_id'] ?? null;
}

/**
 * Get current user role
 * Returns: 'admin', 'owner', or null
 */
function getCurrentUserRole()
{
    return $_SESSION['role'] ?? null;
}

/**
 * Get current user name
 * Returns: string or null
 */
function getCurrentUserName()
{
    return $_SESSION['full_name'] ?? null;
}

/**
 * Get current user email
 * Returns: string or null
 */
function getCurrentUserEmail()
{
    return $_SESSION['email'] ?? null;
}

/**
 * Set user session (called after successful login)
 * Usage: setUserSession($user_array)
 */
function setUserSession($user)
{
    $_SESSION['user_id'] = $user['id'];
    $_SESSION['email'] = $user['email'];
    $_SESSION['role'] = $user['role'];
    $_SESSION['full_name'] = $user['full_name'];
    $_SESSION['logged_in'] = true;
}

/**
 * Clear all session data (called on logout)
 * Usage: clearUserSession()
 */
function clearUserSession()
{
    $_SESSION = [];
    session_destroy();

    // Delete session cookie
    if (isset($_COOKIE[session_name()])) {
        setcookie(session_name(), '', time() - 3600, '/');
    }
}

/**
 * Display user info for debugging (only works in local environment)
 * Usage: debugSession()
 */
function debugSession()
{
    // Only allow in local/development environment
    $isLocal = in_array($_SERVER['SERVER_NAME'] ?? '', ['localhost', '127.0.0.1']);
    if (!$isLocal) {
        return; // Do nothing in production
    }

    echo "<pre>";
    echo "Session ID: " . session_id() . "\n";
    echo "Logged In: " . (isLoggedIn() ? 'Yes' : 'No') . "\n";
    echo "User ID: " . (getCurrentUserId() ?? 'None') . "\n";
    echo "User Role: " . (getCurrentUserRole() ?? 'None') . "\n";
    echo "User Name: " . (getCurrentUserName() ?? 'None') . "\n";
    echo "</pre>";
}

?>