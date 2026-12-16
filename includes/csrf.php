<?php
/**
 * ==========================================================
 * BH FINDER - CSRF Protection Helper Functions
 * ==========================================================
 * Provides CSRF token generation and validation
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 1.0
 * ==========================================================
 */

// Ensure session is started
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

/**
 * Generate CSRF token
 * Returns: string token
 */
function generateCSRFToken() {
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

/**
 * Validate CSRF token
 * Returns: boolean
 */
function validateCSRFToken($token) {
    if (empty($token) || empty($_SESSION['csrf_token'])) {
        return false;
    }
    return hash_equals($_SESSION['csrf_token'], $token);
}

/**
 * Get CSRF token field HTML
 * Returns: string HTML input field
 */
function csrfField() {
    return '<input type="hidden" name="csrf_token" value="' . htmlspecialchars(generateCSRFToken()) . '">';
}

/**
 * Verify CSRF token from POST request
 * Dies with error message if invalid
 */
function verifyCSRFToken() {
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        $token = $_POST['csrf_token'] ?? '';
        if (!validateCSRFToken($token)) {
            http_response_code(403);
            die('Invalid security token. Please refresh the page and try again.');
        }
    }
}

?>
