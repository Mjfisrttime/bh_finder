<?php
// ============================================
// BH FINDER - ESSENTIAL PHP CODE SNIPPETS
// Copy-paste these as needed
// ============================================

// ============================================
// 1. DATABASE CONNECTION (config/database.php)
// ============================================
<?php
$host = 'localhost';
$dbname = 'bh_finder';
$username = 'root';
$password = ''; // empty for XAMPP default

try {
    $pdo = new PDO("mysql:host=$host;dbname=$dbname;charset=utf8mb4", $username, $password);
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    $pdo->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
} catch(PDOException $e) {
    die("Connection failed: " . $e->getMessage());
}
?>

// ============================================
// 2. SESSION START (includes/session.php)  
// ============================================
<?php
session_start();

// Helper function to check if user is logged in
function isLoggedIn() {
    return isset($_SESSION['user_id']);
}

// Helper function to check if user is admin
function isAdmin() {
    return isset($_SESSION['role']) && $_SESSION['role'] === 'admin';
}

// Helper function to check if user is owner
function isOwner() {
    return isset($_SESSION['role']) && $_SESSION['role'] === 'owner';
}
?>

// ============================================
// 3. AUTH CHECK (includes/auth_check.php)
// ============================================
<?php
require_once '../includes/session.php';

// Redirect to login if not logged in
if (!isLoggedIn()) {
    header('Location: ../auth/login.php');
    exit();
}
?>

// ============================================
// 4. ADMIN AUTH CHECK (includes/admin_auth.php)
// ============================================
<?php
require_once '../includes/session.php';

// Check if logged in AND is admin
if (!isLoggedIn() || !isAdmin()) {
    header('Location: ../auth/login.php');
    exit();
}
?>

// ============================================
// 5. REGISTRATION (auth/register.php)
// ============================================
<?php
require_once '../config/database.php';
session_start();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $email = trim($_POST['email']);
    $password = $_POST['password'];
    $confirm_password = $_POST['confirm_password'];
    $full_name = trim($_POST['full_name']);
    $phone = trim($_POST['phone']);
    
    $errors = [];
    
    // Validation
    if (empty($email) || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
        $errors[] = "Valid email is required";
    }
    
    if (strlen($password) < 6) {
        $errors[] = "Password must be at least 6 characters";
    }
    
    if ($password !== $confirm_password) {
        $errors[] = "Passwords do not match";
    }
    
    if (empty($full_name)) {
        $errors[] = "Full name is required";
    }
    
    // Check if email already exists
    if (empty($errors)) {
        $stmt = $pdo->prepare("SELECT id FROM users WHERE email = ?");
        $stmt->execute([$email]);
        if ($stmt->fetch()) {
            $errors[] = "Email already registered";
        }
    }
    
    // Insert new user
    if (empty($errors)) {
        $hashed_password = password_hash($password, PASSWORD_DEFAULT);
        
        $stmt = $pdo->prepare("INSERT INTO users (email, password, role, full_name, phone) VALUES (?, ?, 'owner', ?, ?)");
        
        if ($stmt->execute([$email, $hashed_password, $full_name, $phone])) {
            $_SESSION['success'] = "Registration successful! Please login.";
            header('Location: login.php');
            exit();
        } else {
            $errors[] = "Registration failed. Please try again.";
        }
    }
}
?>

// ============================================
// 6. LOGIN (auth/login.php)
// ============================================
<?php
require_once '../config/database.php';
session_start();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $email = trim($_POST['email']);
    $password = $_POST['password'];
    
    $errors = [];
    
    if (empty($email) || empty($password)) {
        $errors[] = "All fields are required";
    }
    
    if (empty($errors)) {
        $stmt = $pdo->prepare("SELECT * FROM users WHERE email = ?");
        $stmt->execute([$email]);
        $user = $stmt->fetch();
        
        if ($user && password_verify($password, $user['password'])) {
            // Login successful
            $_SESSION['user_id'] = $user['id'];
            $_SESSION['email'] = $user['email'];
            $_SESSION['role'] = $user['role'];
            $_SESSION['full_name'] = $user['full_name'];
            
            // Redirect based on role
            if ($user['role'] === 'admin') {
                header('Location: ../admin/dashboard.php');
            } else {
                header('Location: ../owner/dashboard.php');
            }
            exit();
        } else {
            $errors[] = "Invalid email or password";
        }
    }
}
?>

// ============================================
// 7. LOGOUT (auth/logout.php)
// ============================================
<?php
session_start();
session_destroy();
header('Location: login.php');
exit();
?>

// ============================================
// 8. ADD BOARDING HOUSE (admin/add_boarding_house.php)
// ============================================
<?php
require_once '../includes/admin_auth.php';
require_once '../config/database.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $owner_id = $_POST['owner_id'];
    $name = trim($_POST['name']);
    $address = trim($_POST['address']);
    $city = trim($_POST['city']);
    $barangay = trim($_POST['barangay']);
    $description = trim($_POST['description']);
    $contact_number = trim($_POST['contact_number']);
    
    $errors = [];
    
    // Validation
    if (empty($name) || empty($address) || empty($city)) {
        $errors[] = "Name, address, and city are required";
    }
    
    if (empty($errors)) {
        $stmt = $pdo->prepare("INSERT INTO boarding_houses (owner_id, name, address, city, barangay, description, contact_number) VALUES (?, ?, ?, ?, ?, ?, ?)");
        
        if ($stmt->execute([$owner_id, $name, $address, $city, $barangay, $description, $contact_number])) {
            $_SESSION['success'] = "Boarding house added successfully!";
            header('Location: boarding_houses.php');
            exit();
        } else {
            $errors[] = "Failed to add boarding house";
        }
    }
}

// Fetch all owners for dropdown
$owners = $pdo->query("SELECT id, full_name FROM users WHERE role = 'owner' ORDER BY full_name")->fetchAll();
?>

// ============================================
// 9. EDIT BOARDING HOUSE (admin/edit_boarding_house.php)
// ============================================
<?php
require_once '../includes/admin_auth.php';
require_once '../config/database.php';

$bh_id = $_GET['id'] ?? 0;

// Fetch boarding house data
$stmt = $pdo->prepare("SELECT * FROM boarding_houses WHERE id = ?");
$stmt->execute([$bh_id]);
$bh = $stmt->fetch();

if (!$bh) {
    $_SESSION['error'] = "Boarding house not found";
    header('Location: boarding_houses.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $owner_id = $_POST['owner_id'];
    $name = trim($_POST['name']);
    $address = trim($_POST['address']);
    $city = trim($_POST['city']);
    $barangay = trim($_POST['barangay']);
    $description = trim($_POST['description']);
    $contact_number = trim($_POST['contact_number']);
    
    $stmt = $pdo->prepare("UPDATE boarding_houses SET owner_id = ?, name = ?, address = ?, city = ?, barangay = ?, description = ?, contact_number = ? WHERE id = ?");
    
    if ($stmt->execute([$owner_id, $name, $address, $city, $barangay, $description, $contact_number, $bh_id])) {
        $_SESSION['success'] = "Boarding house updated successfully!";
        header('Location: boarding_houses.php');
        exit();
    }
}
?>

// ============================================
// 10. DELETE BOARDING HOUSE (admin/delete_boarding_house.php)
// ============================================
<?php
require_once '../includes/admin_auth.php';
require_once '../config/database.php';

$bh_id = $_GET['id'] ?? 0;

$stmt = $pdo->prepare("DELETE FROM boarding_houses WHERE id = ?");

if ($stmt->execute([$bh_id])) {
    $_SESSION['success'] = "Boarding house deleted successfully!";
} else {
    $_SESSION['error'] = "Failed to delete boarding house";
}

header('Location: boarding_houses.php');
exit();
?>

// ============================================
// 11. ADD ROOM (admin/add_room.php)
// ============================================
<?php
require_once '../includes/admin_auth.php';
require_once '../config/database.php';

$bh_id = $_GET['bh_id'] ?? 0;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $room_number = trim($_POST['room_number']);
    $price = $_POST['price'];
    $capacity = $_POST['capacity'];
    $status = $_POST['status'];
    $has_wifi = isset($_POST['has_wifi']) ? 1 : 0;
    $has_ac = isset($_POST['has_ac']) ? 1 : 0;
    $has_bathroom = isset($_POST['has_bathroom']) ? 1 : 0;
    $has_kitchen = isset($_POST['has_kitchen']) ? 1 : 0;
    $has_parking = isset($_POST['has_parking']) ? 1 : 0;
    $description = trim($_POST['description']);
    
    $stmt = $pdo->prepare("INSERT INTO rooms (bh_id, room_number, price, capacity, status, has_wifi, has_ac, has_bathroom, has_kitchen, has_parking, description) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
    
    if ($stmt->execute([$bh_id, $room_number, $price, $capacity, $status, $has_wifi, $has_ac, $has_bathroom, $has_kitchen, $has_parking, $description])) {
        $_SESSION['success'] = "Room added successfully!";
        header('Location: rooms.php?bh_id=' . $bh_id);
        exit();
    }
}
?>

// ============================================
// 12. AI RECOMMENDATION ENGINE (includes/ai_engine.php)
// ============================================
<?php
function calculateMatchScore($room, $preferences) {
    $score = 0;
    
    // Price matching (40 points)
    if ($room['price'] <= $preferences['max_budget']) {
        $score += 40;
    }
    
    // Location matching (30 points)
    if ($room['city'] == $preferences['city']) {
        $score += 30;
    }
    
    // Amenity matching (30 points total, 6 per amenity)
    if (isset($preferences['wifi']) && $preferences['wifi'] && $room['has_wifi']) {
        $score += 6;
    }
    if (isset($preferences['ac']) && $preferences['ac'] && $room['has_ac']) {
        $score += 6;
    }
    if (isset($preferences['bathroom']) && $preferences['bathroom'] && $room['has_bathroom']) {
        $score += 6;
    }
    if (isset($preferences['kitchen']) && $preferences['kitchen'] && $room['has_kitchen']) {
        $score += 6;
    }
    if (isset($preferences['parking']) && $preferences['parking'] && $room['has_parking']) {
        $score += 6;
    }
    
    return $score;
}

function getRecommendations($pdo, $preferences) {
    // Fetch all available rooms with boarding house info
    $query = "SELECT r.*, bh.name as bh_name, bh.address, bh.city, bh.contact_number 
              FROM rooms r 
              JOIN boarding_houses bh ON r.bh_id = bh.id 
              WHERE r.status = 'available'";
    
    $stmt = $pdo->query($query);
    $rooms = $stmt->fetchAll();
    
    // Calculate match score for each room
    $recommendations = [];
    foreach ($rooms as $room) {
        $room['match_score'] = calculateMatchScore($room, $preferences);
        $recommendations[] = $room;
    }
    
    // Sort by match score (highest first)
    usort($recommendations, function($a, $b) {
        return $b['match_score'] - $a['match_score'];
    });
    
    return $recommendations;
}

function getScoreBreakdown($room, $preferences) {
    $breakdown = [];
    
    // Price check
    if ($room['price'] <= $preferences['max_budget']) {
        $breakdown[] = "Price: ✓ (Within budget)";
    } else {
        $breakdown[] = "Price: ✗ (Above budget)";
    }
    
    // Location check
    if ($room['city'] == $preferences['city']) {
        $breakdown[] = "Location: ✓ (Preferred city)";
    } else {
        $breakdown[] = "Location: ✗ (Different city)";
    }
    
    // Amenity count
    $matched = 0;
    $total = 0;
    
    if (isset($preferences['wifi'])) {
        $total++;
        if ($room['has_wifi']) $matched++;
    }
    if (isset($preferences['ac'])) {
        $total++;
        if ($room['has_ac']) $matched++;
    }
    if (isset($preferences['bathroom'])) {
        $total++;
        if ($room['has_bathroom']) $matched++;
    }
    if (isset($preferences['kitchen'])) {
        $total++;
        if ($room['has_kitchen']) $matched++;
    }
    if (isset($preferences['parking'])) {
        $total++;
        if ($room['has_parking']) $matched++;
    }
    
    $breakdown[] = "Amenities: $matched/$total matched";
    
    return implode(" | ", $breakdown);
}
?>

// ============================================
// 13. SEARCH RESULTS (search_results.php)
// ============================================
<?php
require_once 'config/database.php';
require_once 'includes/ai_engine.php';
session_start();

// Get search preferences from form
$preferences = [
    'max_budget' => $_POST['max_budget'] ?? 10000,
    'city' => $_POST['city'] ?? '',
    'wifi' => isset($_POST['wifi']),
    'ac' => isset($_POST['ac']),
    'bathroom' => isset($_POST['bathroom']),
    'kitchen' => isset($_POST['kitchen']),
    'parking' => isset($_POST['parking'])
];

// Get AI recommendations
$recommendations = getRecommendations($pdo, $preferences);
?>

// ============================================
// 14. OWNER - CHECK OWNERSHIP (owner/check_ownership.php)
// ============================================
<?php
function checkBHOwnership($pdo, $bh_id, $owner_id) {
    $stmt = $pdo->prepare("SELECT id FROM boarding_houses WHERE id = ? AND owner_id = ?");
    $stmt->execute([$bh_id, $owner_id]);
    return $stmt->fetch() !== false;
}

function checkRoomOwnership($pdo, $room_id, $owner_id) {
    $stmt = $pdo->prepare("SELECT r.id FROM rooms r 
                          JOIN boarding_houses bh ON r.bh_id = bh.id 
                          WHERE r.id = ? AND bh.owner_id = ?");
    $stmt->execute([$room_id, $owner_id]);
    return $stmt->fetch() !== false;
}

// Usage example:
// if (!checkBHOwnership($pdo, $bh_id, $_SESSION['user_id'])) {
//     $_SESSION['error'] = "Unauthorized access";
//     header('Location: dashboard.php');
//     exit();
// }
?>

// ============================================
// 15. DISPLAY SUCCESS/ERROR MESSAGES (includes/messages.php)
// ============================================
<?php
function displayMessages() {
    if (isset($_SESSION['success'])) {
        echo '<div class="alert alert-success alert-dismissible fade show" role="alert">';
        echo htmlspecialchars($_SESSION['success']);
        echo '<button type="button" class="btn-close" data-bs-dismiss="alert"></button>';
        echo '</div>';
        unset($_SESSION['success']);
    }
    
    if (isset($_SESSION['error'])) {
        echo '<div class="alert alert-danger alert-dismissible fade show" role="alert">';
        echo htmlspecialchars($_SESSION['error']);
        echo '<button type="button" class="btn-close" data-bs-dismiss="alert"></button>';
        echo '</div>';
        unset($_SESSION['error']);
    }
}

// Usage in any page:
// require_once 'includes/messages.php';
// displayMessages();
?>

// ============================================
// 16. SANITIZE OUTPUT (Security)
// ============================================
<?php
function sanitize($data) {
    return htmlspecialchars($data, ENT_QUOTES, 'UTF-8');
}

// Usage:
// echo sanitize($user_input);
// Instead of: echo $user_input; (vulnerable to XSS)
?>

// ============================================
// 17. PAGINATION (Optional but useful)
// ============================================
<?php
function paginate($pdo, $table, $per_page = 10) {
    $page = isset($_GET['page']) ? (int)$_GET['page'] : 1;
    $offset = ($page - 1) * $per_page;
    
    // Get total count
    $total = $pdo->query("SELECT COUNT(*) FROM $table")->fetchColumn();
    $total_pages = ceil($total / $per_page);
    
    // Get paginated results
    $stmt = $pdo->prepare("SELECT * FROM $table LIMIT ? OFFSET ?");
    $stmt->bindValue(1, $per_page, PDO::PARAM_INT);
    $stmt->bindValue(2, $offset, PDO::PARAM_INT);
    $stmt->execute();
    $results = $stmt->fetchAll();
    
    return [
        'results' => $results,
        'current_page' => $page,
        'total_pages' => $total_pages,
        'total_records' => $total
    ];
}
?>

// ============================================
// 18. GET STATISTICS (Dashboard)
// ============================================
<?php
function getAdminStats($pdo) {
    $stats = [];
    
    // Total boarding houses
    $stats['total_bh'] = $pdo->query("SELECT COUNT(*) FROM boarding_houses")->fetchColumn();
    
    // Total rooms
    $stats['total_rooms'] = $pdo->query("SELECT COUNT(*) FROM rooms")->fetchColumn();
    
    // Available rooms
    $stats['available_rooms'] = $pdo->query("SELECT COUNT(*) FROM rooms WHERE status = 'available'")->fetchColumn();
    
    // Total owners
    $stats['total_owners'] = $pdo->query("SELECT COUNT(*) FROM users WHERE role = 'owner'")->fetchColumn();
    
    return $stats;
}

function getOwnerStats($pdo, $owner_id) {
    $stats = [];
    
    // Total boarding houses owned
    $stmt = $pdo->prepare("SELECT COUNT(*) FROM boarding_houses WHERE owner_id = ?");
    $stmt->execute([$owner_id]);
    $stats['total_bh'] = $stmt->fetchColumn();
    
    // Total rooms
    $stmt = $pdo->prepare("SELECT COUNT(*) FROM rooms r 
                          JOIN boarding_houses bh ON r.bh_id = bh.id 
                          WHERE bh.owner_id = ?");
    $stmt->execute([$owner_id]);
    $stats['total_rooms'] = $stmt->fetchColumn();
    
    // Available rooms
    $stmt = $pdo->prepare("SELECT COUNT(*) FROM rooms r 
                          JOIN boarding_houses bh ON r.bh_id = bh.id 
                          WHERE bh.owner_id = ? AND r.status = 'available'");
    $stmt->execute([$owner_id]);
    $stats['available_rooms'] = $stmt->fetchColumn();
    
    return $stats;
}
?>

// ============================================
// NOTES:
// - Always use prepared statements (prevents SQL injection)
// - Always hash passwords (never store plain text)
// - Always validate user input
// - Always check ownership for owner operations
// - Always sanitize output (prevents XSS)
// - Always use sessions for authentication
// ============================================
?>