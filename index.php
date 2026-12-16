<?php
/**
 * ==========================================================
 * BH FINDER - Public Homepage (Redesigned & Responsive)
 * ==========================================================
 * Beautiful, modern landing page with AI-powered search
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 2.1 (Fully Responsive & Mobile-Optimized)
 * ==========================================================
 */

session_start();
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/includes/csrf.php';

$cities = [];
if ($pdo) {
    try {
        // Use prepared statement instead of direct query()
        $stmt = $pdo->prepare("SELECT DISTINCT city FROM boarding_houses ORDER BY city ASC");
        $stmt->execute();
        $cities = $stmt->fetchAll(PDO::FETCH_COLUMN);
    } catch (PDOException $e) {
        error_log("Error fetching cities: " . $e->getMessage());
        $cities = ['Tandag City', 'San Miguel', 'Other'];
    }
} else {
    $cities = ['Tandag City', 'San Miguel', 'Other'];
}

$isLoggedIn = isset($_SESSION['user_id']);
$userName = isset($_SESSION['full_name']) ? $_SESSION['full_name'] : '';
$userRole = isset($_SESSION['role']) ? $_SESSION['role'] : '';
$pageTitle = "BH FINDER - Find Your Perfect Boarding House";

// Include header
require_once __DIR__ . '/views/partials/header.php';
?>

<link rel="stylesheet" href="css/index.css">


<!-- HERO SECTION -->
<div class="hero">
    <div class="hero-content">
        <h1>🏠 Find Your Perfect Boarding House</h1>
        <p>AI-powered search to match your budget, location, and lifestyle needs</p>
    </div>
</div>

<!-- SEARCH FORM -->
<div class="search-section">
    <div class="container-fluid">
        <div class="search-card">
            <h3><i class="fas fa-search"></i> Search Boarding Houses</h3>
            <form method="POST" action="search_results.php">
                <?php echo csrfField(); ?>

                <div class="row g-3 g-md-4">
                    <!-- Budget -->
                    <div class="col-lg-6">
                        <div class="form-group">
                            <label class="form-label">📊 Maximum Budget</label>
                            <input type="range" class="range-slider" id="budgetRange" name="max_budget" min="1000"
                                max="20000" value="5000" step="500">
                            <div class="budget-display">₱<span id="budgetValue">5,000</span></div>
                        </div>
                    </div>

                    <!-- City -->
                    <div class="col-lg-6">
                        <div class="form-group">
                            <label class="form-label">📍 City/Location</label>
                            <select class="form-select" id="city" name="city" required>
                                <option value="">Select a city...</option>
                                <?php foreach ($cities as $city): ?>
                                    <option value="<?php echo htmlspecialchars($city); ?>">
                                        <?php echo htmlspecialchars($city); ?>
                                    </option>
                                <?php endforeach; ?>
                            </select>
                        </div>
                    </div>
                </div>

                <!-- Amenities -->
                <div class="form-group">
                    <label class="form-label">🏠 Amenities</label>
                    <div class="amenities-group">
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="wifi" name="wifi" value="1">
                            <label class="form-check-label" for="wifi">📶 WiFi</label>
                        </div>
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="ac" name="ac" value="1">
                            <label class="form-check-label" for="ac">❄️ AC</label>
                        </div>
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="bathroom" name="bathroom" value="1">
                            <label class="form-check-label" for="bathroom">🚿 Bathroom</label>
                        </div>
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="kitchen" name="kitchen" value="1">
                            <label class="form-check-label" for="kitchen">🍳 Kitchen</label>
                        </div>
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" id="parking" name="parking" value="1">
                            <label class="form-check-label" for="parking">🚗 Parking</label>
                        </div>
                    </div>
                </div>

                <!-- Search Button -->
                <button type="submit" class="btn-search">
                    <i class="fas fa-search"></i> Find My Room
                </button>
            </form>

            <!-- Map Button -->
            <div class="map-button-section">
                <p>Or browse all boarding houses on an interactive map:</p>
                <a href="public/map.php" class="btn-view-map">
                    <i class="fas fa-map"></i> Browse All on Map
                </a>
            </div>
        </div>
    </div>
</div>

<!-- FEATURES SECTION -->
<div class="features-section">
    <div class="container-fluid px-3 px-md-4">
        <h2 class="features-title">Why Choose BH FINDER?</h2>
        <div class="row g-3 g-md-4">
            <div class="col-lg-4 col-md-6">
                <div class="feature-card">
                    <div class="feature-icon">
                        <i class="fas fa-robot"></i>
                    </div>
                    <h4>AI-Powered Matching</h4>
                    <p>Our intelligent algorithm matches your preferences with the perfect boarding house for your
                        needs.</p>
                </div>
            </div>
            <div class="col-lg-4 col-md-6">
                <div class="feature-card">
                    <div class="feature-icon">
                        <i class="fas fa-bolt"></i>
                    </div>
                    <h4>Fast & Easy Search</h4>
                    <p>Find available rooms in seconds with our streamlined search process and real-time updates.</p>
                </div>
            </div>
            <div class="col-lg-4 col-md-6">
                <div class="feature-card">
                    <div class="feature-icon">
                        <i class="fas fa-shield-alt"></i>
                    </div>
                    <h4>Verified Listings</h4>
                    <p>All boarding houses and listings are verified and regularly updated for your safety.</p>
                </div>
            </div>
        </div>
    </div>
</div>

<script>
    // Budget slider functionality
    document.getElementById('budgetRange').addEventListener('input', function () {
        document.getElementById('budgetValue').textContent = parseInt(this.value).toLocaleString();
    });

    // Initialize on page load
    window.addEventListener('load', function () {
        document.getElementById('budgetValue').textContent = parseInt(document.getElementById('budgetRange').value).toLocaleString();
    });

    // Add smooth scroll behavior
    document.querySelectorAll('a[href^="#"]').forEach(anchor => {
        anchor.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                target.scrollIntoView({
                    behavior: 'smooth',
                    block: 'start'
                });
            }
        });
    });
</script>

<?php
// Include footer
require_once __DIR__ . '/views/partials/footer.php';
?>