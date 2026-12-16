<?php
/**
 * ==========================================================
 * BH FINDER - Search Results Page with Map
 * ==========================================================
 * Modern UI/UX with Bootstrap
 * Displays AI-ranked recommendations based on user search
 * LEAFLET VERSION - NO API KEY NEEDED!
 * ----------------------------------------------------------
 * Author: Mistiso Judyawon
 * Version: 3.3 (Leaflet + OpenStreetMap)
 * ==========================================================
 */

session_start();
require_once 'config/database.php';
require_once 'includes/csrf.php';
require_once 'models/ai_engine.php';
require_once 'models/search_logger.php';
require_once 'models/ai_training_orchestrator.php';

// Validate CSRF on POST requests
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    verifyCSRFToken();
}

$hybrid_available = file_exists('models/RoomTierClassifier.php');
if ($hybrid_available) {
    require_once 'models/RoomTierClassifier.php';
    $classifier = new RoomTierClassifier($pdo);
}

// Collect preferences from form
$preferences = [
    'max_budget' => (int) ($_GET['max_budget'] ?? $_POST['max_budget'] ?? 5000),
    'city' => htmlspecialchars(trim($_GET['city'] ?? $_POST['city'] ?? '')),
    'wifi' => isset($_GET['wifi']) || isset($_POST['wifi']) ? 1 : 0,
    'ac' => isset($_GET['ac']) || isset($_POST['ac']) ? 1 : 0,
    'bathroom' => isset($_GET['bathroom']) || isset($_POST['bathroom']) ? 1 : 0,
    'kitchen' => isset($_GET['kitchen']) || isset($_POST['kitchen']) ? 1 : 0,
    'parking' => isset($_GET['parking']) || isset($_POST['parking']) ? 1 : 0
];


// Store search preferences in session (for later logging)
$_SESSION['last_search_budget'] = $preferences['max_budget'];
$_SESSION['last_search_wifi'] = $preferences['wifi'];
$_SESSION['last_search_ac'] = $preferences['ac'];
$_SESSION['last_search_bathroom'] = $preferences['bathroom'];
$_SESSION['last_search_kitchen'] = $preferences['kitchen'];
$_SESSION['last_search_parking'] = $preferences['parking'];
$_SESSION['last_search_city'] = $preferences['city'];

error_log("Search preferences: " . json_encode($preferences));

/*if (empty($preferences['city'])) {
    header('Location: index.php');
    exit;
}*/
if (empty($preferences['city']) && empty($_GET['city'])) {
    header('Location: index.php');
    exit;
}

$recommendations = getRecommendations($preferences, $pdo, 100);

try {
    error_log("🔍 Attempting to log search...");

    $stmt = $pdo->prepare("
        INSERT INTO search_logs (
            user_id, city, budget,
            wants_wifi, wants_ac, wants_bathroom, wants_kitchen, wants_parking,
            results_count
        )
        VALUES (
            :user_id, :city, :budget,
            :wifi, :ac, :bathroom, :kitchen, :parking,
            :results_count
        )
    ");

    $result = $stmt->execute([
        ':user_id' => isset($_SESSION['user_id']) ? $_SESSION['user_id'] : null,
        ':city' => $preferences['city'],
        ':budget' => $preferences['max_budget'],
        ':wifi' => $preferences['wifi'],
        ':ac' => $preferences['ac'],
        ':bathroom' => $preferences['bathroom'],
        ':kitchen' => $preferences['kitchen'],
        ':parking' => $preferences['parking'],
        ':results_count' => count($recommendations)
    ]);

    if ($result) {
        error_log("✅ Search logged successfully! Insert ID: " . $pdo->lastInsertId());
    }

} catch (PDOException $e) {
    error_log("❌ Failed to log search: " . $e->getMessage());
}

error_log("Found " . count($recommendations) . " recommendations");

// === AUTO TRAIN AI IF NEEDED ===
try {
    $trainResult = autoTrainIfNeeded($preferences['city'], $pdo);
    error_log("[AutoTrain] " . json_encode($trainResult));
} catch (Exception $e) {
    error_log("[AutoTrain ERROR] " . $e->getMessage());
}


$isLoggedIn = isset($_SESSION['user_id']);
$userName = isset($_SESSION['full_name']) ? $_SESSION['full_name'] : '';
$userRole = isset($_SESSION['role']) ? $_SESSION['role'] : '';

// === PAGINATION ===
$perPage = 10;
$totalResults = count($recommendations);
$totalPages = max(1, ceil($totalResults / $perPage));
$currentPage = max(1, min((int) ($_GET['page'] ?? 1), $totalPages));
$offset = ($currentPage - 1) * $perPage;
$pagedResults = array_slice($recommendations, $offset, $perPage);

$mapMarkersJson = json_encode(array_map(function ($room) {
    return [
        'id' => $room['id'],
        'lat' => floatval($room['latitude'] ?? 0),
        'lng' => floatval($room['longitude'] ?? 0),
        'bhName' => $room['bh_name'],
        'address' => $room['address'],
        'roomNumber' => $room['room_number'],
        'price' => $room['price'],
        'matchScore' => $room['match_score']
    ];
}, $recommendations));
?>

<?php
$pageTitle = "Search Results - BH FINDER";
require_once 'views/partials/header.php';
?>
<!-- Leaflet CSS (NO API KEY NEEDED!) -->
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css" />
<link rel="stylesheet" href="css/search.css">

<!-- PAGE HEADER -->
<div class="page-header">
    <div class="container-main">
        <h1><i class="fas fa-search"></i> Search Results</h1>
        <p>AI-matched boarding houses for your preferences</p>
    </div>
</div>

<?php if (!empty($_GET)): ?>
    <div class="container-main">
        <div class="alert alert-info mb-3">
            🔍 Results filtered from map selection
        </div>
    </div>
<?php endif; ?>



<div class="container-main">
    <!-- APPLIED FILTERS -->
    <div class="filters-card">
        <div class="filters-header">
            <i class="fas fa-filter"></i> Applied Filters
        </div>
        <div class="d-flex flex-wrap align-items-center gap-2">
            <div class="filter-tag">
                <i class="fas fa-map-marker-alt"></i>
                <?php echo htmlspecialchars($preferences['city']); ?>
            </div>
            <div class="filter-tag">
                <i class="fas fa-peso-sign"></i>
                ₱<?php echo number_format($preferences['max_budget']); ?>
            </div>
            <?php if ($preferences['wifi']): ?>
                <div class="filter-tag"><i class="fas fa-wifi"></i> WiFi</div>
            <?php endif; ?>
            <?php if ($preferences['ac']): ?>
                <div class="filter-tag"><i class="fas fa-fan"></i> AC</div>
            <?php endif; ?>
            <?php if ($preferences['bathroom']): ?>
                <div class="filter-tag"><i class="fas fa-droplet"></i> Bath</div>
            <?php endif; ?>
            <?php if ($preferences['kitchen']): ?>
                <div class="filter-tag"><i class="fas fa-utensils"></i> Kitchen</div>
            <?php endif; ?>
            <?php if ($preferences['parking']): ?>
                <div class="filter-tag"><i class="fas fa-car"></i> Parking</div>
            <?php endif; ?>
            <a href="index.php" class="btn btn-clear">
                <i class="fas fa-times"></i> Clear
            </a>
        </div>
    </div>

    <!-- RESULTS LAYOUT -->
    <div class="results-layout">
        <!-- LEFT: RESULTS LIST -->
        <div>
            <div class="results-header">
                <div class="results-count">
                    <strong><?php echo $totalResults; ?></strong>
                    <?php echo $totalResults === 1 ? 'result' : 'results'; ?> found
                    <?php if ($totalPages > 1): ?>
                        <span style="color:#999;font-weight:400;"> — page <?php echo $currentPage; ?> of
                            <?php echo $totalPages; ?></span>
                    <?php endif; ?>
                </div>
            </div>

            <?php if (empty($recommendations)): ?>
                <div class="no-results">
                    <div class="no-results-icon">
                        <i class="fas fa-search"></i>
                    </div>
                    <h3>No Results Found</h3>
                    <p>Sorry, we couldn't find any boarding houses matching your criteria.</p>
                    <p style="color: #999; font-size: clamp(0.8rem, 2vw, 0.9rem);">Try adjusting your filters or budget.
                    </p>
                    <a href="index.php" class="btn btn-primary"
                        style="background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%); border: none;">
                        <i class="fas fa-search"></i> New Search
                    </a>
                </div>
            <?php else: ?>
                <?php foreach ($pagedResults as $room): ?>
                    <?php
                    // Get room tier classification
                    $tier = null;
                    $tier_class = '';
                    $tier_label = '';

                    if ($hybrid_available) {
                        try {
                            $classification = $classifier->getClassification($room['id']);
                            $tier = $classification['tier'];

                            // Set tier styling
                            if ($tier === 'LOW') {
                                $tier_class = 'tier-low';
                                $tier_label = 'BASIC';
                            } elseif ($tier === 'MID') {
                                $tier_class = 'tier-mid';
                                $tier_label = 'STANDARD';
                            } elseif ($tier === 'HIGH') {
                                $tier_class = 'tier-high';
                                $tier_label = 'PREMIUM';
                            }
                        } catch (Exception $e) {
                            // Silently fail if classification not available
                        }
                    }

                    $score = $room['match_score'];
                    $matchClass = $score == 100 ? 'match-100' : ($score >= 70 ? 'match-high' : ($score >= 40 ? 'match-medium' : 'match-low'));
                    ?>
                    <?php
                    $score = $room['match_score'];
                    $matchClass = $score == 100 ? 'match-100' : ($score >= 70 ? 'match-high' : ($score >= 40 ? 'match-medium' : 'match-low'));
                    ?>
                    <div class="result-card" data-room-id="<?php echo $room['id']; ?>">
                        <!-- IMAGE ON LEFT -->
                        <div class="card-image">
                            <?php if (!empty($room['photo_filename'])): ?>
                                <img src="owner/uploads/rooms/<?php echo htmlspecialchars($room['photo_filename']); ?>"
                                    alt="Room <?php echo htmlspecialchars($room['room_number']); ?>">
                            <?php else: ?>
                                <i class="fas fa-home"></i>
                            <?php endif; ?>
                        </div>

                        <div class="card-content">
                            <!-- HEADER -->
                            <div class="card-header-row">
                                <div>
                                    <h3 class="card-title">
                                        <?php echo htmlspecialchars($room['bh_name']); ?>
                                        <?php if ($tier): ?>
                                            <span class="tier-badge <?php echo $tier_class; ?>">
                                                <?php echo $tier_label; ?>
                                            </span>
                                        <?php endif; ?>
                                    </h3>
                                    <div class="card-subtitle">
                                        <i class="fas fa-map-marker-alt"></i>
                                        <?php echo htmlspecialchars($room['address']); ?>,
                                        <?php echo htmlspecialchars($room['city']); ?>
                                    </div>
                                </div>
                                <div class="match-badge <?php echo $matchClass; ?>">
                                    <div class="match-badge-score"><?php echo $score; ?>%</div>
                                    <div class="match-badge-label">Match</div>
                                </div>
                            </div>

                            <!-- DETAILS -->
                            <div class="card-details">
                                <div class="detail-item">
                                    <div class="detail-label"><i class="fas fa-peso-sign"></i> Price</div>
                                    <div class="detail-value">₱<?php echo number_format($room['price']); ?>/mo</div>
                                </div>

                                <div class="detail-item">
                                    <div class="detail-label"><i class="fas fa-users"></i> Capacity</div>
                                    <div class="detail-value"><?php echo $room['capacity']; ?>
                                        person<?php echo $room['capacity'] > 1 ? 's' : ''; ?></div>
                                </div>

                                <div class="detail-item">
                                    <div class="detail-label"><i class="fas fa-phone"></i> Contact</div>
                                    <div class="detail-value"><?php echo htmlspecialchars($room['bh_contact']); ?></div>
                                </div>
                            </div>


                            <!-- FEATURES -->
                            <?php if ($room['has_wifi'] || $room['has_ac'] || $room['has_bathroom'] || $room['has_kitchen'] || $room['has_parking']): ?>
                                <div class="card-features">
                                    <div class="feature-text">Features:</div>
                                    <div class="features-list">
                                        <?php if ($room['has_wifi']): ?>
                                            <span class="feature-badge"><i class="fas fa-wifi"></i> WiFi</span>
                                        <?php endif; ?>
                                        <?php if ($room['has_ac']): ?>
                                            <span class="feature-badge"><i class="fas fa-fan"></i> AC</span>
                                        <?php endif; ?>
                                        <?php if ($room['has_bathroom']): ?>
                                            <span class="feature-badge"><i class="fas fa-bath"></i> Bath</span>
                                        <?php endif; ?>
                                        <?php if ($room['has_kitchen']): ?>
                                            <span class="feature-badge"><i class="fas fa-utensils"></i> Kitchen</span>
                                        <?php endif; ?>
                                        <?php if ($room['has_parking']): ?>
                                            <span class="feature-badge"><i class="fas fa-car"></i> Parking</span>
                                        <?php endif; ?>
                                    </div>
                                </div>
                            <?php endif; ?>

                            <!-- DESCRIPTION -->
                            <?php if (!empty($room['description'])): ?>
                                <div class="card-description">
                                    <?php echo nl2br(htmlspecialchars(substr($room['description'], 0, 120))); ?>
                                    <?php if (strlen($room['description']) > 120): ?>
                                        ...
                                    <?php endif; ?>
                                </div>
                            <?php endif; ?>

                            <!-- ACTION BUTTONS -->
                            <div class="card-actions">
                                <button class="btn-contact"
                                    onclick="contactBH('<?php echo htmlspecialchars($room['bh_contact']); ?>', <?php echo $room['id']; ?>)">
                                    <i class="fas fa-comments"></i> Contact
                                </button>
                            </div>
                        </div>
                    </div>
                <?php endforeach; ?>

                <?php if ($totalPages > 1): ?>
                    <!-- PAGINATION -->
                    <nav class="pagination-nav" aria-label="Search results pages">
                        <ul class="pagination">
                                    <?php if ($currentPage > 1): ?>
                                <li class="page-item">
                                    <a class="page-link"
                                        href="?<?php echo http_build_query(array_merge($preferences, ['page' => $currentPage - 1])); ?>">
                                        <i class="fas fa-chevron-left"></i> Prev
                                    </a>
                                </li>
                                    <?php endif; ?>

                                    <?php
                                    $startPage = max(1, $currentPage - 2);
                                    $endPage = min($totalPages, $currentPage + 2);
                                    if ($startPage > 1): ?>
                                <li class="page-item"><a class="page-link"
                                        href="?<?php echo http_build_query(array_merge($preferences, ['page' => 1])); ?>">1</a></li>
                           <?php if ($startPage > 2): ?>
                                    <li class="page-item disabled"><span class="page-link">…</span></li><?php endif; ?>
                          <?php endif; ?>

                   <?php for ($p = $startPage; $p <= $endPage; $p++): ?>
                                <li class="page-item <?php echo $p === $currentPage ? 'active' : ''; ?>">
                                    <a class="page-link"
                                        href="?<?php echo http_build_query(array_merge($preferences, ['page' => $p])); ?>"><?php echo $p; ?></a>
                                </li>
                          <?php endfor; ?>

                       <?php if ($endPage < $totalPages): ?>
                         <?php if ($endPage < $totalPages - 1): ?>
                                    <li class="page-item disabled"><span class="page-link">…</span></li><?php endif; ?>
                                <li class="page-item"><a class="page-link"
                                        href="?<?php echo http_build_query(array_merge($preferences, ['page' => $totalPages])); ?>"><?php echo $totalPages; ?></a>
                                </li>
                          <?php endif; ?>

                       <?php if ($currentPage < $totalPages): ?>
                                <li class="page-item">
                                    <a class="page-link"
                                        href="?<?php echo http_build_query(array_merge($preferences, ['page' => $currentPage + 1])); ?>">
                                        Next <i class="fas fa-chevron-right"></i>
                                    </a>
                                </li>
                          <?php endif; ?>
                        </ul>
                    </nav>
                <?php endif; ?>
            <?php endif; ?>
        </div>

        <!-- RIGHT: MAP (Desktop) -->
        <div class="map-container">
            <div class="map-card">
                <div class="map-header">
                    <h3 class="map-title">
                        <i class="fas fa-map"></i> Map View
                    </h3>
                    <p class="map-subtitle">Click markers to view details</p>
                </div>
                <div id="search-map"></div>
            </div>
        </div>
    </div>
</div>

<!-- Leaflet JS (NO API KEY NEEDED!) -->
<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>

<!-- Map Script - Leaflet Version -->
<script>
    const mapMarkers = <?php echo $mapMarkersJson; ?>;

    let map;
    let markers = [];
    let markerLayer = L.featureGroup();

    function initSearchMap() {
        if (mapMarkers.length === 0) {
            console.log('No markers to display');
            return;
        }

        const center = mapMarkers.length > 0
            ? { lat: mapMarkers[0].lat, lng: mapMarkers[0].lng }
            : { lat: 8.4694, lng: 126.2383 };

        // Initialize Leaflet map
        map = L.map('search-map').setView([center.lat, center.lng], 14);

        // Add OpenStreetMap tiles (FREE - no API key needed!)
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            attribution: '© OpenStreetMap contributors',
            maxZoom: 19
        }).addTo(map);

        console.log('✅ Map initialized with', mapMarkers.length, 'markers');

        markerLayer.addTo(map);

        mapMarkers.forEach((room, index) => {
            if (room.lat === 0 || room.lng === 0 || !room.lat || !room.lng) {
                return;
            }

            // Create custom marker with number
            const markerHtml = `
                    <div style="
                        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                        color: white;
                        width: 40px;
                        height: 40px;
                        border-radius: 50%;
                        display: flex;
                        align-items: center;
                        justify-content: center;
                        font-weight: 700;
                        font-size: 1rem;
                        border: 3px solid white;
                        box-shadow: 0 2px 8px rgba(0,0,0,0.2);
                    ">
                        ${index + 1}
                    </div>
                `;

            const icon = L.divIcon({
                html: markerHtml,
                className: 'custom-marker',
                iconSize: [40, 40],
                iconAnchor: [20, 20],
                popupAnchor: [0, -20]
            });

            const marker = L.marker([room.lat, room.lng], {
                icon: icon,
                title: room.bhName
            }).bindPopup(`
                    <div style="padding: 12px; max-width: 250px; font-family: 'Segoe UI', sans-serif; font-size: 0.9rem;">
                        <h6 style="margin: 0 0 6px 0; font-weight: 700; color: #333;">${room.bhName}</h6>
                        <p style="margin: 3px 0; font-size: 0.85rem; color: #667eea;">
                            <i class="fas fa-door-closed"></i> Room #${room.roomNumber}
                        </p>
                        <p style="margin: 3px 0; font-size: 0.85rem; color: #666;">
                            📍 ${room.address}
                        </p>
                        <p style="margin: 6px 0; font-size: 0.9rem; color: #333;">
                            <strong>₱${room.price.toLocaleString()}</strong>/month
                        </p>
                        <p style="margin: 6px 0 0 0; padding-top: 6px; border-top: 1px solid #eee;">
                            <span style="display: inline-block; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 2px 8px; border-radius: 12px; font-weight: 600; font-size: 0.8rem;">
                                ${room.matchScore}% Match
                            </span>
                        </p>
                    </div>
                `);

            marker.on('click', function () {
                // Scroll to matching card
                const card = document.querySelector(`[data-room-id="${room.id}"]`);
                if (card) {
                    card.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    card.style.boxShadow = '0 10px 30px rgba(102, 126, 234, 0.2)';
                    setTimeout(() => {
                        card.style.boxShadow = '0 2px 15px rgba(0, 0, 0, 0.08)';
                    }, 500);
                }
            });

            markerLayer.addLayer(marker);
            markers.push(marker);
        });

        // Auto-fit bounds to show all markers
        if (markers.length > 1) {
            map.fitBounds(markerLayer.getBounds().pad(0.1));
        } else if (markers.length === 1) {
            map.setView([markers[0].getLatLng().lat, markers[0].getLatLng().lng], 15);
        }

        console.log('✅ Map fitted to', markers.length, 'markers');
    }

    document.addEventListener('DOMContentLoaded', initSearchMap);

    function contactBH(phone, roomId) {
        // Log training data via AJAX (no delay to user)
        fetch('log_room_click.php', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: 'room_id=' + roomId
        }).catch(err => console.error('Logging error:', err));

        // Open WhatsApp immediately (no wait for logging)
        const message = `Hi, I'm interested in one of your rooms from BH FINDER!`;
        const encodedMessage = encodeURIComponent(message);
        window.open(`https://wa.me/${phone.replace(/[^0-9]/g, '')}?text=${encodedMessage}`, '_blank');
    }

    // Hover animation on card hover
    document.querySelectorAll('.result-card').forEach(card => {
        card.addEventListener('mouseenter', function () {
            const roomId = this.getAttribute('data-room-id');
            const marker = markers.find((m, i) => mapMarkers[i].id == roomId);
            if (marker) {
                marker.setZIndexOffset(1000);
                const el = marker.getElement();
                if (el) el.style.transform = 'scale(1.15)';
            }
        });

        card.addEventListener('mouseleave', function () {
            const roomId = this.getAttribute('data-room-id');
            const marker = markers.find((m, i) => mapMarkers[i].id == roomId);
            if (marker) {
                marker.setZIndexOffset(0);
                const el = marker.getElement();
                if (el) el.style.transform = 'scale(1)';
            }
        });
    });
</script>

<script src="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/js/bootstrap.bundle.min.js"></script>

</body>

</html>