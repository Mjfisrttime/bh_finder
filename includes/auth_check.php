<?php
// includes/auth_check.php
// AUTHORIZATION & PERMISSION CHECKS

require_once __DIR__ . '/session.php';

// ===== REDIRECT FUNCTIONS =====

/**
 * Redirect to login if not logged in
 * Usage: redirectIfNotLoggedIn();
 * Put this at the top of protected pages
 */
function redirectIfNotLoggedIn() {
    if (!isLoggedIn()) {
        $_SESSION['redirect_message'] = "You must login first";
        header('Location: ../auth/login.php');
        exit();
    }
}

/**
 * Redirect to login if not admin
 * Usage: redirectIfNotAdmin();
 * Put this at the top of admin-only pages
 */
function redirectIfNotAdmin() {
    if (!isAdmin()) {
        $_SESSION['error_message'] = "You do not have admin access";
        header('Location: ../auth/login.php');
        exit();
    }
}

/**
 * Redirect to login if not owner
 * Usage: redirectIfNotOwner();
 * Put this at the top of owner-only pages
 */
function redirectIfNotOwner() {
    if (!isOwner()) {
        $_SESSION['error_message'] = "You do not have owner access";
        header('Location: ../auth/login.php');
        exit();
    }
}

/**
 * Redirect to dashboard if already logged in
 * Usage: redirectIfLoggedIn();
 * Put this on login/register pages (don't show if already logged in)
 */
function redirectIfLoggedIn() {
    if (isLoggedIn()) {
        // Redirect to appropriate dashboard
        if (isAdmin()) {
            header('Location: ../admin/dashboard.php');
        } else {
            header('Location: ../owner/dashboard.php');
        }
        exit();
    }
}

// ===== PERMISSION CHECK FUNCTIONS =====

/**
 * Check if user is admin (returns boolean, doesn't redirect)
 * Usage: if (checkIsAdmin()) { ... }
 */
function checkIsAdmin() {
    return isAdmin();
}

/**
 * Check if user is owner (returns boolean, doesn't redirect)
 * Usage: if (checkIsOwner()) { ... }
 */
function checkIsOwner() {
    return isOwner();
}

/**
 * Check if user owns a specific boarding house
 * Usage: if (checkOwnership($pdo, $bh_id, $user_id)) { ... }
 */
function checkOwnership($pdo, $bh_id, $user_id) {
    $stmt = $pdo->prepare("SELECT id FROM boarding_houses WHERE id = ? AND owner_id = ?");
    $stmt->execute([$bh_id, $user_id]);
    return $stmt->fetch() !== false;
}

/**
 * Check if user owns a specific room
 * Usage: if (checkRoomOwnership($pdo, $room_id, $user_id)) { ... }
 */
function checkRoomOwnership($pdo, $room_id, $user_id) {
    $stmt = $pdo->prepare("
        SELECT r.id FROM rooms r
        JOIN boarding_houses bh ON r.bh_id = bh.id
        WHERE r.id = ? AND bh.owner_id = ?
    ");
    $stmt->execute([$room_id, $user_id]);
    return $stmt->fetch() !== false;
}

// ===== ERROR MESSAGE DISPLAY =====

/**
 * Display error message from session
 * Usage: displayErrorMessage();
 * Put this at top of page you want to show errors
 */
function displayErrorMessage() {
    if (isset($_SESSION['error_message'])) {
        echo '<div class="alert alert-danger alert-dismissible fade show" role="alert">';
        echo htmlspecialchars($_SESSION['error_message']);
        echo '<button type="button" class="btn-close" data-bs-dismiss="alert"></button>';
        echo '</div>';
        unset($_SESSION['error_message']);
    }
}

/**
 * Display redirect message from session
 * Usage: displayRedirectMessage();
 */
function displayRedirectMessage() {
    if (isset($_SESSION['redirect_message'])) {
        echo '<div class="alert alert-info alert-dismissible fade show" role="alert">';
        echo htmlspecialchars($_SESSION['redirect_message']);
        echo '<button type="button" class="btn-close" data-bs-dismiss="alert"></button>';
        echo '</div>';
        unset($_SESSION['redirect_message']);
    }
}

?>